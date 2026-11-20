@tool
extends Area3D
class_name Chunk3D

signal setup_finished
signal loaded
signal unloaded
signal limit_loaded_physics
signal limit_loaded_visual

## Determines behavior of chunk when unloaded
enum UnloadMode { 
	FULL,  			## When unloaded, physics system is frozen and chunk is hidden.
	LIMIT_PHYSICS, 	## Chunk is hidden, but physics system continues running.
	LIMIT_VISUAL, 	## Chunk physics is frozen and chunk is only rendered on limited visual layers.
	LIMIT 			## Combines LIMIT_VISUAL and LIMIT_PHYSICS.
}

enum LoadMode { NONE, IGNORE, LIMIT, FULL }

@export var ignored_objects: Array[Node]
@export var managed_objects: Array[Node]
## Node3Ds whose transforms should be reset when chunk is unloaded
@export var volatile_objects: Array[Node3D]

@export_group("Override Chunk Settings")
@export_custom(PROPERTY_HINT_GROUP_ENABLE, "") var override_defaults := false
@export var unload_mode: UnloadMode
## Objects which can fully load chunk when entering it
@export_flags_3d_physics var transient_1_layers := 256
## Objects which only load physics when entering chunk
@export_flags_3d_physics var transient_2_layers := 512
## If chunk is visually limit loaded, all VisualInstance3Ds will be changed to render on this layer
@export_flags_3d_render var limited_visual_layers := 2
## If greater than 0, visual limit load mode will only affect VisualInstance3Ds that are on these layers
@export_flags_3d_render var limited_visual_mask := 1


var loader: Node3D

var _volatile_transforms: Array[Transform3D]
var _visual_instances: Array[VisualInstance3D]
var _initial_visual_layers: Array[int]
## Objects which are hidden on unload, regardless of mode.
var _simple_hide_objects: Array[VisualInstance3D]
var _was_limit_loaded_visual := false

func _ready() -> void:
	if Engine.is_editor_hint(): return

	setup()
	unload(true)


func setup() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)

	# Ensure mask watches for specials layers
	collision_mask |= transient_1_layers
	collision_mask |= transient_2_layers

	var children := get_children()

	# Remove all non-managed objects and managed objects that shouldn't be reparented
	for obj: Node in ignored_objects + managed_objects:
		if obj == null: continue
		var idx := obj.get_index()
		if len(children) > idx and children[idx] == obj:
			children[idx] = null

	# Reparent managed children
	loader = Node3D.new()
	add_child(loader)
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

	setup_finished.emit()


func _update_load_state(physics:=LoadMode.FULL, visual:=LoadMode.FULL) -> void:
	# Physics LIMIT and FULL modes are the same.
	var physics_loader: Callable
	match physics:
		LoadMode.FULL,LoadMode.LIMIT:
			physics_loader = func(obj): obj.process_mode = Node.PROCESS_MODE_INHERIT
		LoadMode.NONE:
			physics_loader = func(obj): obj.process_mode = Node.PROCESS_MODE_DISABLED
		LoadMode.IGNORE,_:
			physics_loader = func(obj): pass

	# Visual LIMIT mode starts the same as FULL, but has additional step later on.
	var visual_loader: Callable
	match visual:
		LoadMode.FULL, LoadMode.LIMIT:
			visual_loader = func(obj): obj.show()
		LoadMode.NONE:
			visual_loader = func(obj): obj.hide()
		LoadMode.IGNORE,_:
			visual_loader = func(obj): pass

	for child in managed_objects + [loader]:
		physics_loader.call(child)
		visual_loader.call(child)

	# if visual LIMIT mode, only render on selected layers
	if visual == LoadMode.LIMIT:
		_was_limit_loaded_visual = true
		if len(_visual_instances) == 0:
			_retrieve_visual_instances(true)
		else:
			for obj in _visual_instances:
				obj.layers = limited_visual_layers
	elif _was_limit_loaded_visual:
		_was_limit_loaded_visual = false
		for i in len(_visual_instances):
			_visual_instances[i].layers = _initial_visual_layers[i]


func fully_load() -> void:
	_update_load_state()
	loaded.emit()


func unload(suppress_signal:=false) -> void:
	for i in len(volatile_objects):
		volatile_objects[i].global_transform = _volatile_transforms[i]

	var visual_mode: LoadMode
	var physics_mode: LoadMode
	match unload_mode:
		UnloadMode.FULL:
			visual_mode = LoadMode.NONE
			physics_mode = LoadMode.NONE
		UnloadMode.LIMIT_PHYSICS:
			visual_mode = LoadMode.NONE
			physics_mode = LoadMode.LIMIT
		UnloadMode.LIMIT_VISUAL:
			visual_mode = LoadMode.LIMIT
			physics_mode = LoadMode.NONE
		UnloadMode.LIMIT:
			visual_mode = LoadMode.LIMIT
			physics_mode = LoadMode.LIMIT

	_update_load_state(physics_mode, visual_mode)
	if not suppress_signal:
		unloaded.emit()


func limited_load_visual() -> void:
	_update_load_state(LoadMode.NONE, LoadMode.LIMIT)
	limit_loaded_visual.emit()


func limited_load_physics() -> void:
	_update_load_state(LoadMode.LIMIT, LoadMode.NONE)
	limit_loaded_physics.emit()


func limited_load() -> void:
	_update_load_state(LoadMode.LIMIT, LoadMode.LIMIT)
	limit_loaded_physics.emit()
	limit_loaded_visual.emit()


func _on_body_entered(body: Node3D) -> void:
	fully_load()


func _on_body_exited(body: Node3D) -> void:
	unload()


# Not the most efficient method, but will only be called on-demand by chunks who need it.
# I would restrict this to the editor, but I'm worried I/the user will forget to call this method everytime they change
# something about the chunk.
func _retrieve_visual_instances(update_layer_value:=false) -> void:
	_visual_instances = []
	_initial_visual_layers = []
	var children = []

	# Ensure no ignored objects or their descendents are included.
	for child in find_children("", "VisualInstance3D", true, false):
		var flag := true
		for obj in ignored_objects:
			flag = flag and not obj.is_ancestor_of(child)

		if flag:
			children.append(child)

	# Since these objects were manually whitelisted, no extra checks are needed.
	for obj in managed_objects:
		children.append_array(obj.find_children("", "VisualInstance3D", true, false))


	# Only include child if their direct parent isn't already included
	for child: VisualInstance3D in children:
		var parent := child.get_parent()
		if not parent is VisualInstance3D or not parent in _visual_instances: 
			if limited_visual_mask > 0 and not child.layers & limited_visual_mask:
				continue

			_visual_instances.append(child)
			_initial_visual_layers.append(child.layers)

			if update_layer_value:
				child.layers = limited_visual_layers
