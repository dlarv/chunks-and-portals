@tool
extends Node
class_name ChunkLink
## Update its target Chunk3D's load state when linked Chunk3Ds are loaded/unloaded.

const ChunkState := Chunk3D.ChunkState
const UPDATE_DELAY := 0.001

@export var disabled := false
@export var linked_chunks: Array[Chunk3D]
## If null, defaults to ChunkLink's parent
@export var target_chunk: Chunk3D

## State target_chunk should be in when linked target_chunk is loaded
@export_storage var load_mode := ChunkState.NIL

var is_chunk_loaded: bool:
	get:
		if Engine.is_editor_hint() or target_chunk == null: return false
		return target_chunk.is_loaded

var _timer: Timer

func _ready() -> void:
	if Engine.is_editor_hint(): return

	if load_mode == ChunkState.NIL:
		load_mode = ProjectSettings.get_setting("chunks_and_portals/chunk_submodules/chunk_link_load_mode", ChunkState.PARTIAL_BOTH)

	if target_chunk != null:
		pass
	elif get_parent() is Chunk3D:
		target_chunk = get_parent()
	else:
		push_warning("ChunkLink(%s) is not child of Chunk3D and doesn't have an override.")
		return

	target_chunk.ignore_object(self)

	target_chunk.loaded.connect(_start_timer)
	target_chunk.unloaded.connect(_start_timer)

	for link in linked_chunks:
		link.loaded.connect(_start_timer)
		link.unloaded.connect(_start_timer)
	
	_timer = Timer.new()
	_timer.wait_time = UPDATE_DELAY
	_timer.one_shot = true
	_timer.autostart = false
	_timer.timeout.connect(_update_state)
	add_child(_timer)


func _get_configuration_warnings() -> PackedStringArray:
	if not get_parent() is Chunk3D and target_chunk == null:
		return ["ChunkLink needs to have a target Chunk3D. Either have this object be direct child of Chunk3D or set a Chunk3D in the inspector."]
	return []


func _partially_load_chunk() -> void:
	if target_chunk.current_state == load_mode: return
	target_chunk.partially_load(load_mode)


func _start_timer() -> void:
	_timer.start()


func _update_state() -> void:
	# If target chunk was loaded, no further action needed.
	if target_chunk.is_loaded: return

	# var start := Time.get_ticks_usec()
	# If any linked chunks are loaded, become/stay partially loaded.
	for chunk in linked_chunks:
		if chunk.is_loaded:
			_partially_load_chunk()
			# var end := Time.get_ticks_usec()
			# print("%s: %d" % [target_chunk.name, end - start])
			return


	# Target chunk was partially loaded and is now isolated.
	target_chunk.unload(true)
