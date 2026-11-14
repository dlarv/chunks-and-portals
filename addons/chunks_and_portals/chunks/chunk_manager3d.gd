@tool
extends Node
class_name ChunkManager3D
## Handles setup and multithreading for Chunks. 

@export var managed_chunks: Array[Chunk3D]: 
	set(val): 
		managed_chunks = _validate_managed_chunks(val)
@export_tool_button("Find Chunk Children")
var _find_chunk_children := _find_chunks


func _find_chunks(root: Node=null) -> void:
	if root == null: 
		root = self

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


