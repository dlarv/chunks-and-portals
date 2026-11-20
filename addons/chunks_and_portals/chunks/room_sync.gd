@tool
extends Node
class_name RoomSync

signal loaded
signal unloaded

const UnloadMode := Chunk3D.UnloadMode

@export var links: Array[RoomSync]
## If null, defaults to RoomSync's parent
@export var chunk: Chunk3D
## State chunk should be in when linked chunk is loaded
@export var load_mode: UnloadMode

var is_chunk_loaded := false
var is_limit_loaded := false

func _ready() -> void:
	if Engine.is_editor_hint(): return

	if chunk != null:
		pass
	elif get_parent() is Chunk3D:
		chunk = get_parent()
	else:
		push_warning("RoomSync(%s) is not child of Chunk3D and doesn't have an override.")
		return

	chunk.loaded.connect(_on_chunk_loaded)
	chunk.unloaded.connect(_on_chunk_unloaded)

	for link in links:
		link.loaded.connect(_on_link_loaded)
		link.unloaded.connect(_on_link_unloaded)


func _get_configuration_warnings() -> PackedStringArray:
	if not get_parent() is Chunk3D and chunk == null:
		return ["RoomSync needs to have a target Chunk3D. Either have this object be direct child of Chunk3D or set a Chunk3D in the inspector."]
	return []
	

func _on_link_loaded() -> void: 
	if is_chunk_loaded: 
		return

	_limit_load_chunk()
	is_limit_loaded = true


func _on_link_unloaded() -> void: 
	if is_chunk_loaded: return
	for link in links:
		if link.is_chunk_loaded:
			return

	chunk.unload(true)
	is_limit_loaded = false


func _on_chunk_loaded() -> void:
	is_chunk_loaded = true
	loaded.emit()


func _on_chunk_unloaded() -> void:
	is_chunk_loaded = false
	unloaded.emit()


func _limit_load_chunk() -> void:
	match load_mode:
		UnloadMode.LIMIT_PHYSICS:
			chunk.limit_load_physics()
		UnloadMode.LIMIT_VISUAL:
			chunk.limit_load_visual()
		UnloadMode.LIMIT:
			chunk.limited_load()
		UnloadMode.FULL:
			pass
