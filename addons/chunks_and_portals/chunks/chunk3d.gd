@tool
extends Area3D
class_name Chunk3D

signal setup_finished
signal loaded
signal unloaded

## Determines behavior of chunk when unloaded
enum UnloadMode { 
	FULL,  			## When unloaded, physics system is frozen and chunk is hidden.
	LIMIT_PHYSICS, 	## Chunk is hidden, but physics system continues running.
	LIMIT_VISUAL, 	## Chunk physics is frozen and chunk is only rendered on limited visual layers.
	LIMIT 			## Combines LIMIT_VISUAL and LIMIT_PHYSICS.
}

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

var loader: Node3D

var _volatile_transforms: Array[Transform3D]

func _ready() -> void:
	if Engine.is_editor_hint(): return

	setup()
	unload_chunk()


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
		if children[idx] == obj:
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


func load_chunk() -> void:
	loader.process_mode = Node.PROCESS_MODE_INHERIT
	loader.show()

	for child in managed_objects:
		child.process_mode = Node.PROCESS_MODE_INHERIT
		child.show()

	loaded.emit()


func unload_chunk() -> void:
	for i in len(volatile_objects):
		volatile_objects[i].global_transform = _volatile_transforms[i]

	loader.process_mode = Node.PROCESS_MODE_DISABLED
	loader.hide()

	for child in managed_objects:
		child.process_mode = Node.PROCESS_MODE_DISABLED
		child.hide()
	
	unloaded.emit()


func _on_body_entered(body: Node3D) -> void:
	print(body.name)
	load_chunk()


func _on_body_exited(body: Node3D) -> void:
	unload_chunk()
