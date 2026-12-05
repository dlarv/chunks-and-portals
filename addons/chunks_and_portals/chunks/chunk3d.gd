@tool
extends Area3D
class_name Chunk3D
## Base class for loading/unloading Nodes based on whether player is within CollisionShape3D.
## 
## Defines an area which, when entered by player or similar entity, will become active. Can independently control both physics (using process_mode) or visuals (setting visiblity and/or render layer). 
## 
## Also provides support for partial loading (e.g. rendering layer only on specific render layers), but this functionality is not provided inside the base class. Please inherit from Chunk3D to implement more specific behavior.

## Emitted after setup if fully completed.
signal setup_finished
## Emitted when Chunk is loaded using Chunk3D.load().
signal loaded
## Emitted when Chunk is unloaded using Chunk3D.unload().
signal unloaded
## Emitted when either visual or physics are partially loaded.
signal partially_loaded
## Emitted whenever state is modified, regardless of call method.
signal chunk_state_updated(new_state: ChunkState)
## Emitted when body enters CollisionShape3D.
signal body_entered_chunk(body: Node3D, new_state: ChunkState)
## Emitted when body exits CollisionShape3D.
signal body_exited_chunk(body: Node3D, new_state: ChunkState)

const VISUAL := 0
const PHYSICS := 1
const SETTINGS_PATH := "chunks_and_portals/global_chunk_settings/"


## Determines behavior of chunk when unloaded.
## Can be used as a bitmap. High nybble encode physics state, lower encode visual.
enum ChunkState { 
	UNLOAD_FULLY = 0x00,   ## When unloaded, physics system is frozen and chunk is hidden.
	UNLOAD_VISUAL = 0x20,  ## Chunk is hidden, but physics system continues running.
	UNLOAD_PHYSICS = 0x02, ## Physics system is frozen, but Chunk continues to render.
	PARTIAL_VISUAL = 0x01, ## Chunk physics is frozen and chunk is only rendered on limited visual layers.
	PARTIAL_BOTH = 0x11,   ## Like LIMIT_VISUAL, but physics isn't frozen.
	LOAD_FULLY = 0x22,	   ## Chunk will be fully loaded at all times.
	NIL = -1,			   ## For internal use only
}

## Determines behaviour when loading Chunk, either fully or partially.
## Applied independently to both visuals and physics.
enum ChunkSubState { 
	NONE = 0, 			## Fully hide | Disable process mode.
	PARTIAL = 1, 		## Partially load visuals/physics.
	FULL = 2,			## Fully Show | Enable process mode.
	IGNORE = 3, 		## Do not change state from current mode.
}

## Objects which should not be loaded/unloaded by Chunk.
@export var ignored_objects: Array[Node]
## Whitelist for objects that should be loaded/unloaded by Chunk, but otherwise wouldn't be.
## e.g. objects which are not child of Chunk.
@export var managed_objects: Array[Node]

## When Chunk is unloaded, determines which state it should be. See ChunkState for more info.
@export_storage var unload_mode := ChunkState.NIL

var loader: Node3D = null
var is_loaded := false
var current_state := ChunkState.LOAD_FULLY
var current_physics_state: ChunkSubState:
	get:
		return current_state >> 4 as ChunkSubState
	set(val):
		current_state = (current_state & 0x0F) + (val << 4) as ChunkState
var current_visual_state: ChunkSubState:
	get:
		return current_state & 0x0F as ChunkSubState
	set(val):
		current_state = (current_state & 0xF0) + val as ChunkState


func _init() -> void:
	collision_layer = 0
	collision_mask = 0


func _ready() -> void:
	if Engine.is_editor_hint(): return
	if unload_mode == ChunkState.NIL:
		unload_mode = ProjectSettings.get_setting(SETTINGS_PATH + "unload_mode", ChunkState.UNLOAD_FULLY)

	setup()

	# Manually unload chunk, as most logic is unnecessary.
	# var visual_mode := get_sub_state(VISUAL, unload_mode)
	# var physics_mode := get_sub_state(PHYSICS, unload_mode)
	_update_state(unload_mode)


func setup() -> void:
	var children := get_children()
	loader = Node3D.new()
	add_child(loader)

	# Connect signals
	if not body_entered.is_connected(_on_chunk_entered):
		body_entered.connect(_on_chunk_entered)
	if not body_exited.is_connected(_on_chunk_exited):
		body_exited.connect(_on_chunk_exited)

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

	setup_finished.emit()


## Executes logic to modify managed_object states.
func _update_state(next_state:=ChunkState.LOAD_FULLY) -> void:
	# Preserve previous state for later logic.
	var prev_physics_state := current_physics_state
	var prev_visual_state := current_visual_state
	var prev_state := current_state

	# Only update current state if not IGNORE.
	_modify_chunk_state(next_state)

	# Skip logic if no changes are to be made
	# After _modify_chunk_state() call, since that will account for any ChunkSubState.IGNORE values provided.
	if prev_state == current_state:
		return

	# Update managed objects
	var physics_loader := get_loader(PHYSICS, prev_physics_state, current_physics_state)
	var visual_loader := get_loader(VISUAL, prev_visual_state, current_visual_state)

	if physics_loader != NO_OP or visual_loader != NO_OP:
		for child in managed_objects + [loader]:
			physics_loader.call(child)
			visual_loader.call(child)

	chunk_state_updated.emit(current_state)


## Updates current_state components only if next_state isn't IGNORE.
func _modify_chunk_state(next_state: ChunkState) -> void:
	var physics := next_state >> 4 as ChunkSubState
	var visual := next_state & 0x0F as ChunkSubState
	if physics != ChunkSubState.IGNORE:
		current_physics_state = physics
	if visual != ChunkSubState.IGNORE:
		current_visual_state = visual

	is_loaded = current_state == ChunkState.LOAD_FULLY


## Fully loads both physics and visual components of Chunk, then emits loaded signal.
## If unload_mode_override is provided, Chunk state will be changed to that.
func fully_load(load_mode_override:=ChunkState.NIL) -> void:
	if load_mode_override == ChunkState.NIL:
		load_mode_override = ChunkState.LOAD_FULLY
	_update_state(load_mode_override)
	loaded.emit()

## Unloads one or both components of Chunk, then emits unloaded signal.
## If unload_mode_override is provided, Chunk state will be changed to that.
func unload(suppress_signal:=false, unload_mode_override:=ChunkState.NIL) -> void:
	is_loaded = false

	if unload_mode_override < 0 or unload_mode_override > len(ChunkState):
		unload_mode_override = unload_mode

	_update_state(unload_mode_override)

	if not suppress_signal:
		unloaded.emit()


## Partially loads one or both components of Chunk.
## If unload_mode_override is provided, Chunk state will be changed to that.
func partially_load(override:=ChunkState.NIL) -> void:
	if override == -1:
		override = ChunkState.PARTIAL_BOTH

	_update_state(override)
	partially_loaded.emit()


## Add an object to this array's whitelist.
## Returns true if object wasn't previously managed by Chunk, but now is.
func add_object(node: Node) -> bool:
	if not node in managed_objects:
		print("Added to %s" % name)
		managed_objects.append(node)
		return true
	return false


## Remove an object to this array's whitelist. 
## Returns true if object was previously managed by Chunk and no longer is.
func remove_object(node: Node) -> bool:
	var idx := managed_objects.find(node)
	if idx > -1:
		print("Removed from %s" % name)
		managed_objects.remove_at(idx)
		return true
	return false


## Remove object from managed nodes. 
## Returns true if object was previously managed by Chunk and no longer is.
func ignore_object(node: Node) -> bool:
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


## Called when object enters CollisionShape3D.
## Override to provide custom logic.
func _on_chunk_entered(body: Node3D) -> void:
	body_entered_chunk.emit(body, current_state)
	fully_load()


## Called when object exits CollisionShape3D.
## Override to provide custom logic.
func _on_chunk_exited(body: Node3D) -> void:
	body_exited_chunk.emit(body, current_state)
	unload()


# Not the most efficient method, but will only be called on-demand by chunks who need it.
# I would restrict this to the editor, but I'm worried I/the user will forget to call this method everytime they change something about the chunk.
func _retrieve_visual_instances(mask: int, rids: Array, layers: Array, override_layer:=-1) -> void:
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
		if not parent is VisualInstance3D or not parent.get_instance() in rids: 
			if not child.layers & mask:
				continue

			var rid := child.get_instance()
			layers.append(child.layers)
			rids.append(rid)

			if override_layer > -1:
				RenderingServer.instance_set_layer_mask(rid, override_layer)


## Converts ChunkState into ChunkSubState.
## select: should be either Chunk3D.VISUAL or Chunk3D.PHYSICS.
static func get_sub_state(select: int, mode: ChunkState) -> ChunkSubState:
	if select == VISUAL:
		return mode & 0x0F as ChunkSubState
	return mode >> 4 as ChunkSubState


## Returns a Callable that is applied to every managed node.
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


## Returned by Chunk3D.get_loader() when substate is IGNORE.
static func NO_OP(_obj): pass


func _property_can_revert(property: StringName) -> bool:
	return property == "unload_mode"


func _property_get_revert(_property: StringName) -> Variant:
	return ProjectSettings.get_setting("chunks_and_portals/global_chunk_settings/unload_mode", ChunkState.UNLOAD_FULLY)
