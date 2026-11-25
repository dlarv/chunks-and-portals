@tool
extends Area3D
class_name Chunk3D
## Load/unload Nodes based on player proximity.
## 
## Defines an area which, when entered by player or similar entity, will become active. Can independently control both physics (using process_mode) or visuals (setting visiblity and/or render layer). Visuals can also be fully or partially loaded/unloaded (Trying to partially load physics will result in same behavior as fully loading).

signal setup_finished
signal loaded
signal unloaded
## Fires when is neither fully loaded or fully unloaded
signal partially_loaded
signal updated_load_state(physics: ChunkSubState, visual: ChunkSubState)

const VISUAL := 0
const PHYSICS := 1
const VOLATILE_GROUP_TAG := "CHUNK_VOLATILE"

## Determines behavior of chunk when unloaded.
enum ChunkState { 
	UNLOAD_FULLY,  	## When unloaded, physics system is frozen and chunk is hidden.
	UNLOAD_VISUAL,  ## Chunk is hidden, but physics system continues running.
	UNLOAD_PHYSICS, ## Physics system is frozen, but Chunk continues to render.
	PARTIAL_VISUAL, ## Chunk physics is frozen and chunk is only rendered on limited visual layers.
	PARTIAL_BOTH, 	## Like LIMIT_VISUAL, but physics isn't frozen.
	LOAD_FULLY,		## Chunk will be fully loaded at all times.
}

## Determines behaviour when loading Chunk, either fully or partially.
## Applied independently to both visuals and physics.
enum ChunkSubState { 
	NONE, 			## Fully hide | Disable process mode.
	IGNORE, 		## Do not change state from current mode.
	PARTIAL, 		## Partially load visuals/physics.
	FULL 			## Fully Show | Enable process mode.
}

## Objects which should not be loaded/unloaded by Chunk.
@export var ignored_objects: Array[Node]
## Whitelist for objects that should be loaded/unloaded by Chunk, but otherwise wouldn't be.
## e.g. objects which are not child of Chunk.
@export var managed_objects: Array[Node]
## Node3Ds whose transforms should be reset when chunk is unloaded.
@export var volatile_objects: Array[Node3D]

@export_group("Override Chunk Settings")
@export_custom(PROPERTY_HINT_GROUP_ENABLE, "") var override_defaults := false
## When Chunk is unloaded, determines which state it should be. See ChunkState for more info.
@export var unload_mode: ChunkState
## Objects which can fully load chunk when entering it
@export_flags_3d_physics var transient_1_layers := 256
## Objects which only load physics when entering chunk
@export_flags_3d_physics var transient_2_layers := 512
## If chunk's visuals are partially unloaded, all VisualInstance3Ds will be changed to only render on these layers.
## Once chunk is fully loaded/unloaded, render layers will be reverted to original values.
@export_flags_3d_render var limited_visual_layers := 2
## If greater than 0, partially unloading visuals will only affect VisualInstance3Ds that are on these layers.
@export_flags_3d_render var limited_visual_mask := 1

var loader: Node3D = null
var is_loaded := false
var current_physics_state := ChunkSubState.FULL
var current_visual_state := ChunkSubState.FULL

var _volatile_transforms: Array[Transform3D]
var _initial_visual_layers: Array[int]
var _visual_rids: Array[RID] = []


func _ready() -> void:
	if Engine.is_editor_hint(): return

	setup()
	# Manually unload chunk, as most logic is unnecessary.
	var visual_mode := get_load_mode(VISUAL, unload_mode)
	var physics_mode := get_load_mode(PHYSICS, unload_mode)
	_update_load_state(physics_mode, visual_mode)


func setup() -> void:
	var children := get_children()
	loader = Node3D.new()
	add_child(loader)

	# Connect signals
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)

	# Ensure mask watches for specials layers
	collision_mask |= transient_1_layers
	collision_mask |= transient_2_layers

	# Remove all non-managed objects and managed objects that shouldn't be reparented
	for obj: Node in ignored_objects + managed_objects:
		if obj == null: continue
		var idx := obj.get_index()
		if len(children) > idx and children[idx] == obj:
			children[idx] = null

	# Reparent managed children
	for child in children:
		if child == null: continue
		elif child is CollisionShape3D: continue
		child.reparent(loader)

	# Save volatile initial transforms
	_volatile_transforms = []
	for obj in volatile_objects:
		_volatile_transforms.append(obj.global_transform)

		if obj is CollisionObject3D:
			obj.collision_layer |= transient_1_layers
			obj.add_to_group(VOLATILE_GROUP_TAG)

	setup_finished.emit()


func _update_load_state(physics:=ChunkSubState.FULL, visual:=ChunkSubState.FULL) -> void:
	var prev_physics_state := current_physics_state
	var prev_visual_state := current_visual_state

	if physics != ChunkSubState.IGNORE:
		current_physics_state = physics
	if visual != ChunkSubState.IGNORE:
		current_visual_state = visual

	# Skip logic if no changes are to be made
	var ignore_both := false
	if prev_physics_state == current_physics_state:
		physics = ChunkSubState.IGNORE
		ignore_both = true
	if prev_visual_state == current_visual_state:
		visual = ChunkSubState.IGNORE
	else:
		ignore_both = false
	
	# Signals are still emitted, however
	if ignore_both:
		updated_load_state.emit(current_physics_state, current_visual_state)
		return

	# Update managed objects
	var physics_loader := get_loader(PHYSICS, prev_physics_state, current_physics_state)
	var visual_loader := get_loader(VISUAL, prev_visual_state, current_visual_state)

	if physics_loader != NO_OP or visual_loader != NO_OP:
		for child in managed_objects + [loader]:
			physics_loader.call(child)
			visual_loader.call(child)

	# if visual LIMIT mode, only render on selected layers
	if current_visual_state == ChunkSubState.PARTIAL and prev_visual_state != ChunkSubState.PARTIAL:
		if len(_visual_rids) == 0:
			_retrieve_visual_instances(true)
		else:
			for rid in _visual_rids:
				RenderingServer.instance_set_layer_mask(rid, limited_visual_layers)

	elif prev_visual_state == ChunkSubState.PARTIAL and current_physics_state != ChunkSubState.PARTIAL:
		for i in len(_visual_rids):
			RenderingServer.instance_set_layer_mask(_visual_rids[i], _initial_visual_layers[i])

	updated_load_state.emit(current_physics_state, current_visual_state)


func fully_load() -> void:
	_update_load_state()
	is_loaded = true
	loaded.emit()


func unload(suppress_signal:=false, unload_mode_override:ChunkState=-1) -> void:
	is_loaded = false

	for i in len(volatile_objects):
		volatile_objects[i].global_transform = _volatile_transforms[i]

	if unload_mode_override < 0 or unload_mode_override > len(ChunkState):
		unload_mode_override = unload_mode

	var visual_mode := get_load_mode(VISUAL, unload_mode_override)
	var physics_mode := get_load_mode(PHYSICS, unload_mode_override)
	_update_load_state(physics_mode, visual_mode)

	if not suppress_signal:
		unloaded.emit()


func partially_load(override:ChunkState=-1) -> void:
	if override == -1:
		_update_load_state(ChunkSubState.PARTIAL, ChunkSubState.PARTIAL)
	else:
		var visual_mode := get_load_mode(VISUAL, override)
		var physics_mode := get_load_mode(PHYSICS, override)
		_update_load_state(physics_mode, visual_mode)

	partially_loaded.emit()


## Remove object from managed nodes. Returns true if object was previously managed by Chunk.
func remove_object(node: Node) -> bool:
	if node in ignored_objects:
		return false

	ignored_objects.append(node)

	# Check whether node was whitelisted.
	var idx := managed_objects.find(node)
	if idx > -1:
		managed_objects.remove_at(idx)
		return true

	# Chunk has not been initialized yet.
	if loader == null:
		return false

	if loader.is_ancestor_of(node):
		node.reparent(self)
		return true

	return false


func _on_body_entered(body: Node3D) -> void:
	if body.collision_layer & transient_1_layers:
		print("%s loaded" % name)
		fully_load()
	elif body.collision_layer & transient_2_layers and not is_loaded:
		print("%s partially loaded" % name)
		partially_load(ChunkState.UNLOAD_VISUAL)


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group(VOLATILE_GROUP_TAG):
		var idx := volatile_objects.find(body)
		if idx > -1:
			body.global_transform = _volatile_transforms[idx]

	elif body.collision_layer & transient_1_layers:
		print("%s unloaded" % name)
		unload()


func compare_state(mode: ChunkState) -> bool:
	match mode:
		ChunkState.UNLOAD_VISUAL:
			return current_physics_state == ChunkSubState.FULL and current_visual_state == ChunkSubState.NONE
		ChunkState.UNLOAD_PHYSICS:
			return current_physics_state == ChunkSubState.NONE and current_visual_state == ChunkSubState.FULL
		ChunkState.PARTIAL_VISUAL:
			return current_physics_state == ChunkSubState.NONE and current_visual_state == ChunkSubState.PARTIAL
		ChunkState.PARTIAL_BOTH:
			return current_physics_state == ChunkSubState.PARTIAL and current_visual_state == ChunkSubState.PARTIAL
		ChunkState.LOAD_FULLY:
			return current_physics_state == ChunkSubState.FULL and current_visual_state == ChunkSubState.FULL
		ChunkState.UNLOAD_FULLY,_:
			return current_physics_state == ChunkSubState.NONE and current_visual_state == ChunkSubState.NONE


# Not the most efficient method, but will only be called on-demand by chunks who need it.
# I would restrict this to the editor, but I'm worried I/the user will forget to call this method everytime they change something about the chunk.
func _retrieve_visual_instances(update_layer_value:=false) -> void:
	_initial_visual_layers = []
	_visual_rids = []
	var children = []

	# Ensure no ignored objects or their descendents are included.
	for child in find_children("", "VisualInstance3D", true, false):
		var is_not_ignored := true
		for obj in ignored_objects:
			is_not_ignored = is_not_ignored and not obj.is_ancestor_of(child)

		if is_not_ignored:
			children.append(child)

	# Since these objects were manually whitelisted, no extra checks are needed.
	for obj in managed_objects:
		children.append_array(obj.find_children("", "VisualInstance3D", true, false))

	# Only include child if their direct parent isn't already included
	for child: VisualInstance3D in children:
		var parent := child.get_parent()
		if not parent is VisualInstance3D or not parent.get_instance() in _visual_rids: 
			if limited_visual_mask > 0 and not child.layers & limited_visual_mask:
				continue

			var rid := child.get_instance()
			_initial_visual_layers.append(child.layers)
			_visual_rids.append(rid)

			if update_layer_value:
				RenderingServer.instance_set_layer_mask(rid, limited_visual_layers)


static func get_load_mode(select: int, mode: ChunkState) -> ChunkSubState:
	var visual_mode: ChunkSubState
	var physics_mode: ChunkSubState
	match mode:
		ChunkState.UNLOAD_VISUAL:
			visual_mode = ChunkSubState.NONE
			physics_mode = ChunkSubState.FULL
		ChunkState.UNLOAD_PHYSICS:
			visual_mode = ChunkSubState.FULL
			physics_mode = ChunkSubState.NONE
		ChunkState.PARTIAL_VISUAL:
			visual_mode = ChunkSubState.PARTIAL
			physics_mode = ChunkSubState.NONE
		ChunkState.PARTIAL_BOTH:
			visual_mode = ChunkSubState.PARTIAL
			physics_mode = ChunkSubState.PARTIAL
		ChunkState.LOAD_FULLY:
			visual_mode = ChunkSubState.FULL
			physics_mode = ChunkSubState.FULL
		ChunkState.UNLOAD_FULLY,_:
			visual_mode = ChunkSubState.NONE
			physics_mode = ChunkSubState.NONE

	if select == VISUAL:
		return visual_mode
	return physics_mode


static func get_loader(select: int, prev: ChunkSubState, next: ChunkSubState) -> Callable:
	var pos_func: Callable
	var neg_func: Callable
	if select == PHYSICS:
		pos_func = func(obj): obj.process_mode = Node.PROCESS_MODE_INHERIT
		neg_func = func(obj): obj.process_mode = Node.PROCESS_MODE_DISABLED
	else:
		pos_func = func(obj): obj.show()
		neg_func = func(obj): obj.hide()

	# At this stage, PARTIAL and FULL are the same for both visual and physics mode
	if next == ChunkSubState.NONE:
		if prev == ChunkSubState.NONE:
			return NO_OP
		# Next state is NONE, therefore unload
		return neg_func
	elif prev == ChunkSubState.NONE:
		return pos_func

	return NO_OP


static func NO_OP(obj): pass
