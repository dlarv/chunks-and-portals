@tool
extends Node
class_name RoomSync
## Update its target Chunk3D's load state when linked Chunk3Ds are loaded/unloaded.

signal loaded
signal unloaded

const UnloadMode := Chunk3D.UnloadMode

@export var linked_chunks: Array[Chunk3D]
## If null, defaults to RoomSync's parent
@export var target_chunk: Chunk3D
## State target_chunk should be in when linked target_chunk is loaded
@export var load_mode: UnloadMode

var is_chunk_loaded: bool:
	get:
		if Engine.is_editor_hint() or target_chunk == null: return false
		return target_chunk.is_loaded
var is_partially_loaded := false

func _ready() -> void:
	if Engine.is_editor_hint(): return

	if target_chunk != null:
		pass
	elif get_parent() is Chunk3D:
		target_chunk = get_parent()
	else:
		push_warning("RoomSync(%s) is not child of Chunk3D and doesn't have an override.")
		return

	target_chunk.loaded.connect(_on_chunk_loaded)
	target_chunk.unloaded.connect(_on_chunk_unloaded)

	for link in linked_chunks:
		link.loaded.connect(_on_link_loaded)
		link.unloaded.connect(_on_link_unloaded)


func _get_configuration_warnings() -> PackedStringArray:
	if not get_parent() is Chunk3D and target_chunk == null:
		return ["RoomSync needs to have a target Chunk3D. Either have this object be direct child of Chunk3D or set a Chunk3D in the inspector."]
	return []
	

func _on_link_loaded() -> void: 
	if is_chunk_loaded or is_partially_loaded: 
		return

	_partially_load_chunk()
	is_partially_loaded = true


func _on_link_unloaded() -> void: 
	if is_chunk_loaded: return

	for chunk in linked_chunks:
		if chunk.is_loaded:
			return

	target_chunk.unload(true)
	is_partially_loaded = false


func _on_chunk_loaded() -> void:
	is_chunk_loaded = true
	is_partially_loaded = false
	loaded.emit()


func _on_chunk_unloaded() -> void:
	is_chunk_loaded = false
	unloaded.emit()


func _partially_load_chunk() -> void:
	target_chunk.partially_load(load_mode)
