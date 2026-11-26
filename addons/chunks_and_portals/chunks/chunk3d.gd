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
signal body_entered_chunk(body: Node3D, physics_state: ChunkSubState, visual_state: ChunkSubState)
signal body_exited_chunk(body: Node3D, physics_state: ChunkSubState, visual_state: ChunkSubState)

const VISUAL := 0
const PHYSICS := 1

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

## Used in a bitmap to determine how transient object should be used when loading/unloading Chunk.
enum EntityMode {
	MANAGED = 1, 		## If true, reparent object to Loader.
	FULLY_LOAD = 2,		## If true, calls fully_load().
	AFFECT_PHYSICS = 4, ## If true, consider next bit when loading physics. Else, use ChunkSubState.IGNORE.
	FULL_PHYSICS = 8, 	## If true, use ChunkSubState.FULL when loading physics. Else, use ChunkSubState.PARTIAL.
	AFFECT_VISUAL = 16, ## If true, consider next bit when loading visual. Else, use ChunkSubState.IGNORE.
	FULL_VISUAL = 32,	## If true, use ChunkSubState.FULL when loading visual. Else, use ChunkSubState.PARTIAL.
}

## Objects which should not be loaded/unloaded by Chunk.
@export var ignored_objects: Array[Node]
## Whitelist for objects that should be loaded/unloaded by Chunk, but otherwise wouldn't be.
## e.g. objects which are not child of Chunk.
@export var managed_objects: Array[Node]

@export_group("Override Chunk Settings")
@export_custom(PROPERTY_HINT_GROUP_ENABLE, "") var override_defaults := false
## When Chunk is unloaded, determines which state it should be. See ChunkState for more info.
@export var unload_mode: ChunkState

var loader: Node3D = null
var is_loaded := false
var current_physics_state := ChunkSubState.FULL
var current_visual_state := ChunkSubState.FULL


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

	updated_load_state.emit(current_physics_state, current_visual_state)


func fully_load() -> void:
	_update_load_state()
	is_loaded = true
	loaded.emit()


func unload(suppress_signal:=false, unload_mode_override:ChunkState=-1) -> void:
	is_loaded = false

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


func add_object(node: Node) -> bool:
	if not node in managed_objects:
		print("Added to %s" % name)
		managed_objects.append(node)
		return true
	return false


func remove_object(node: Node) -> bool:
	var idx := managed_objects.find(node)
	if idx > -1:
		print("Removed from %s" % name)
		managed_objects.remove_at(idx)
		return true
	return false


## Remove object from managed nodes. Returns true if object was previously managed by Chunk.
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


func _on_chunk_entered(body: Node3D) -> void:
	body_entered_chunk.emit(body, current_physics_state, current_visual_state)


func _on_chunk_exited(body: Node3D) -> void:
	body_exited_chunk.emit(body, current_physics_state, current_visual_state)


func is_in_state(mode: ChunkState) -> bool:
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


## Returns a Callable that is applied to every managed node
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
