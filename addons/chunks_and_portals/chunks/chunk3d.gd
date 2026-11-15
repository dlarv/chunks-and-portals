@tool
extends Area3D
class_name Chunk3D

signal setup_finished
signal loaded
signal unloaded

const TRANSIENT_OBJECT_TAG := "transient_chunk_obj"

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
## Can transient objects load this chunk
@export var is_transient_loadable := false

## Set by ChunkManager when claimed.
@export_storage var chunk_manager_id: int = -1

var loader: Node3D

var _volatile_transforms: Array[Transform3D]

func _ready() -> void:
	if Engine.is_editor_hint(): return
	elif is_externally_managed: return

	setup()
	unload_chunk()


func load_chunk() -> void:
	if disable_on_unload:
		loader.process_mode = Node.PROCESS_MODE_INHERIT
	if hide_on_unload:
		loader.show()

	for child in managed_objects:
		if disable_on_unload:
			child.process_mode = Node.PROCESS_MODE_INHERIT
		if hide_on_unload:
			child.show()

	emit_signal("loaded")


func unload_chunk() -> void:
	for i in len(volatile_objects):
		volatile_objects[i].global_transform = _volatile_transforms[i]

	if disable_on_unload:
		loader.process_mode = Node.PROCESS_MODE_DISABLED
	if hide_on_unload:
		loader.hide()

	for child in managed_objects:
		if disable_on_unload:
			child.process_mode = Node.PROCESS_MODE_DISABLED
		if hide_on_unload:
			child.hide()
	
	emit_signal("unloaded")


func setup() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)

	var children := get_children()

	# Remove all non-managed objects and managed objects that shouldn't be reparented
	for obj: Node in ignored_objects + transient_objects + managed_objects:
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

	# Add transient objects to group
	for obj in transient_objects:
		obj.add_to_group(TRANSIENT_OBJECT_TAG)

	setup_finished.emit()


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group(TRANSIENT_OBJECT_TAG):
		if transient_objects.find(body) == -1:
			transient_objects.append(body)
		if is_transient_loadable:
			load_chunk()
	else:
		load_chunk()


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group(TRANSIENT_OBJECT_TAG):
		var idx :=transient_objects.find(body) 
		if idx > -1:
			transient_objects.remove_at(idx)
	else:
		unload_chunk()
