@tool
extends Node
class_name TargetedLoader
## Used to specifically load/unload a target object, based on linked Chunk's state. Good if target must be treated differently than other managed objects, but cannot simply be ignored.

const ChunkState := Chunk3D.ChunkState
const ChunkSubState := Chunk3D.ChunkSubState

## Defaults to parent if not assigned.
@export var target: Node
## Defaults to parent's parent if not assigned.
@export var linked_chunk: Chunk3D

@export_category("Override Chunk Settings")
@export var load_mode := ChunkState.LOAD_FULLY
@export var partial_load_mode := ChunkState.PARTIAL_BOTH
@export var unload_mode := ChunkState.UNLOAD_FULLY
## If chunk's visuals are partially unloaded, all VisualInstance3Ds will be changed to only render on these layers.
## Once chunk is fully loaded/unloaded, render layers will be reverted to original values.
@export_flags_3d_render var limited_visual_layers := 2
## If greater than 0, partially unloading visuals will only affect VisualInstance3Ds that are on these layers.
@export_flags_3d_render var limited_visual_mask := 1

var _was_limit_loaded_visual := false
var _visual_rids: Array[RID]
var _initial_visual_layers: Array[int]

func _enter_tree() -> void:
	if Engine.is_editor_hint():
		# Don't override target if set manually
		if target == null:
			target = get_parent()

		# Don't override if set manually
		if linked_chunk != null:
			return

		# Find ancestor Chunk3D
		var parent = target.get_parent()
		while parent != null and not parent is Chunk3D:
			parent = parent.get_parent()

		if parent == null or not parent is Chunk3D:
			push_warning("No Chunk3D parent was found. Please assign linked_chunk manually")
		else:
			linked_chunk = parent
	

func _ready():
	if Engine.is_editor_hint():
		return
	if not target:
		push_warning("TargetedLoader(%s) has no target assigned and therefore will be ignored." % get_path())
		return
	if not linked_chunk:
		push_warning("TargetedLoader(%s) is not linked to any Chunk3D and therefore will be ignored." 
			% get_path()
		)
		return
	
	linked_chunk.loaded.connect(_update_target_state.bind(load_mode))
	linked_chunk.unloaded.connect(_update_target_state.bind(unload_mode))
	linked_chunk.partially_loaded.connect(_update_target_state.bind(partial_load_mode))

	# Ensure target is not also managed by linked chunk.
	linked_chunk.ignore_object(target)
	
	_update_target_state(unload_mode)


func _update_target_state(mode: ChunkState) -> void:
	var visual := Chunk3D.get_sub_state(Chunk3D.VISUAL, mode)
	var physics := Chunk3D.get_sub_state(Chunk3D.PHYSICS, mode)

	match physics:
		ChunkSubState.FULL,ChunkSubState.PARTIAL:
			target.process_mode = Node.PROCESS_MODE_INHERIT
		ChunkSubState.NONE:
			target.process_mode = Node.PROCESS_MODE_DISABLED

	match visual:
		ChunkSubState.FULL, ChunkSubState.PARTIAL:
			target.show()
		ChunkSubState.NONE:
			target.hide()
	
	# if visual LIMIT mode, only render on selected layers.
	if visual == ChunkSubState.PARTIAL and not _was_limit_loaded_visual:
		_was_limit_loaded_visual = true
		if len(_visual_rids) == 0:
			_retrieve_visual_instances(true)
		else:
			for rid in _visual_rids:
				RenderingServer.instance_set_layer_mask(rid, limited_visual_layers)
	elif _was_limit_loaded_visual and visual != ChunkSubState.PARTIAL:
		_was_limit_loaded_visual = false
		for i in len(_visual_rids):
			RenderingServer.instance_set_layer_mask(_visual_rids[i], _initial_visual_layers[i])


func _retrieve_visual_instances(update_layer_value:=false) -> void:
	_visual_rids = []
	_initial_visual_layers = []

	var children = target.find_children("", "VisualInstance3D", true, false)

	# Only include child if their direct parent isn't already included
	for child: VisualInstance3D in children:
		var parent := child.get_parent()
		if not parent is VisualInstance3D or not parent.get_instance() in _visual_rids: 
			if not child.layers & limited_visual_mask:
				continue

			var rid := child.get_instance()
			_visual_rids.append(rid)
			_initial_visual_layers.append(child.layers)

			if update_layer_value:
				RenderingServer.instance_set_layer_mask(rid, limited_visual_layers)
