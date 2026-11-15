@tool
extends Node
class_name ChunkManager3D
## Handles setup and multithreading for Chunks. 

@export var managed_chunks: Array[Chunk3D]: 
	set(val): 
		managed_chunks = _validate_managed_chunks(val)
@export_tool_button("Find Chunk Children")
var _find_chunk_children := _find_chunks.bind(self)
@export_tool_button("Find All Chunks in Scene")
var _find_chunk_in_scene := _find_chunks

var _load_thread: Thread
var _unload_thread: Thread

func _ready() -> void:
	if Engine.is_editor_hint(): return
	#setup()


func setup() -> void:
	_load_thread = Thread.new()
	_unload_thread = Thread.new()

	var mid := len(managed_chunks) / 2
	# var _thread_1 := Thread.new()
	# var _thread_2 := Thread.new()
	#
	# _thread_1.start(setup_chunks.bind(managed_chunks.slice(0, mid)))
	# _thread_2.start(setup_chunks.bind(managed_chunks.slice(mid)))
	# _thread_1.wait_to_finish()
	# _thread_2.wait_to_finish()

	# setup_chunks()
	#for chunk in managed_chunks:
		#chunk.setup()
		#chunk.unload_chunk()

func setup_multithreaded() -> void:
	var _thread_1 := Thread.new()
	_thread_1.start(setup_chunks)
	_thread_1.wait_to_finish()
	

func setup_non_deferred() -> void:
	for chunk in managed_chunks:
		chunk.setup()
		chunk.unload_chunk()

func setup_chunks(chunks: Array[Chunk3D]=[]) -> void:
	if len(chunks) == 0:
		chunks = managed_chunks

	for chunk in chunks:
		chunk.call_deferred("setup")
		chunk.call_deferred("unload_chunk")


func _find_chunks(root: Node=null) -> void:
	if root == null: 
		root = EditorInterface.get_edited_scene_root()

	managed_chunks = _validate_managed_chunks(root.find_children("", "Chunk3D", true))


func _validate_managed_chunks(new_list) -> Array[Chunk3D]:
	if new_list == managed_chunks: return managed_chunks

	var old_list := managed_chunks.duplicate()
	var output: Array[Chunk3D] = []

	for chunk: Chunk3D in new_list:
		if claim_chunk(chunk):
			output.append(chunk)

		# Remove from old_list
		var idx: int = old_list.find(chunk)
		if idx > -1:
			old_list.remove_at(idx)
	
	# Unclaim unmanaged chunks
	for chunk: Chunk3D in old_list:
		unclaim_chunk(chunk)
	
	return output


# Return true if successfully claimed chunk (or if chunk was already claimed by this ChunkManager).
func claim_chunk(chunk: Chunk3D) -> bool:
	if chunk.ignore_chunk_manager: 
		return false
	elif chunk.chunk_manager_id == get_instance_id():
		return true

	chunk.chunk_manager_id = get_instance_id()
	return true


# Returns true if chunk was claimed previously by this ChunkManager.
func unclaim_chunk(chunk: Chunk3D, remove:=false) -> bool:
	if chunk.chunk_manager_id != get_instance_id(): 
		return false

	if remove:
		var idx := managed_chunks.find(chunk)
		if idx != -1:
			managed_chunks.remove_at(idx)

	chunk.chunk_manager_id = -1
	return true
