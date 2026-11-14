@tool
extends Area3D
class_name Chunk3D

signal loaded
signal unloaded

## If true, chunk will handle its logic independently from any ChunkManagers
@export var ignore_chunk_manager := false:
	set(val):
		ignore_chunk_manager = val
		if val and chunk_manager_id != -1:
			var manager := instance_from_id(chunk_manager_id)
			manager.unclaim_chunk(self, true)
@export_custom(PROPERTY_USAGE_READ_ONLY, "") var is_externally_managed: bool:
	get: return chunk_manager_id != -1
@export var disable_on_unload := true
@export var hide_on_unload := true
@export var ignored_objects: Array[Node]
@export var managed_objects: Array[Node]
## Node3Ds whose transforms should be reset when chunk is unloaded
@export var volatile_objects: Array[Node3D]
## Objects who can leave the chunk boundaries and should be managed by a different chunk when they do
@export var transient_objects: Array[Node3D]

## Set by ChunkManager when claimed.
@export_storage var chunk_manager_id: int = -1

var loader: Node3D

var _volatile_transforms: Array[Transform3D]

func _ready() -> void:
	if Engine.is_editor_hint(): return

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	var children := get_children()

	# Remove all non-managed objects and managed objects that shouldn't be reparented
	for obj: Node in ignored_objects + transient_objects + managed_objects:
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
	
	unload_chunk()


func load_chunk() -> void:
	if disable_on_unload:
		loader.process_mode = Node.PROCESS_MODE_INHERIT
	if hide_on_unload:
		loader.show()

	for child in managed_objects:
		if disable_on_unload:
			# child.set_deferred("process_mode", Node.PROCESS_MODE_INHERIT)
			child.process_mode = Node.PROCESS_MODE_INHERIT
		if hide_on_unload:
			# child.call_deferred("show")
			child.show()

	# call_deferred("emit_signal", "loaded")
	emit_signal("loaded")


func unload_chunk() -> void:
	for i in len(volatile_objects):
		# volatile_objects[i].set_deferred("global_transform", _volatile_transforms[i])
		volatile_objects[i].global_transform = _volatile_transforms[i]

	if disable_on_unload:
		loader.process_mode = Node.PROCESS_MODE_DISABLED
	if hide_on_unload:
		loader.hide()

	for child in managed_objects:
		if disable_on_unload:
			# child.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)
			child.process_mode = Node.PROCESS_MODE_DISABLED
		if hide_on_unload:
			# child.call_deferred("hide")
			child.hide()
	
	emit_signal("unloaded")


func _on_body_entered(body: Node3D) -> void:
	load_chunk()


func _on_body_exited(body: Node3D) -> void:
	unload_chunk()
