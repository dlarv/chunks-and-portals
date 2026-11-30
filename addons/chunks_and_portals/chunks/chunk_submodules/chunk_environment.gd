extends Node
class_name ChunkEnvironment
## Override the camera's environment only while Chunk is loaded.

static var world_environment: WorldEnvironment = null

@export var environment: Environment
@export var disabled := false
## If null, defaults to parent
@export var target_chunk: Chunk3D
## If true, ChunkEnvironment will search tree for WorldEnvironment node. Otherwise, it will use environment attached to camera.
@export var try_use_world_environment := true

var _prev_environment: Environment = null

func _enter_tree() -> void:
	if Engine.is_editor_hint(): return

	if target_chunk != null:
		pass
	elif get_parent() is Chunk3D:
		target_chunk = get_parent()
	else:
		push_warning("ChunkEnvironment(%s) is not child of Chunk3D and doesn't have an override.")
		return

	process_mode = Node.PROCESS_MODE_ALWAYS

	if try_use_world_environment and world_environment == null:
		var envs := get_tree().get_root().find_children("", "WorldEnvironment", true, false)
		if len(envs) > 0:
			world_environment = envs[0]

	if not target_chunk.loaded.is_connected(_on_chunk_loaded):
		target_chunk.loaded.connect(_on_chunk_loaded)
	if not target_chunk.unloaded.is_connected(_on_chunk_unloaded):
		target_chunk.unloaded.connect(_on_chunk_unloaded)


func _on_chunk_loaded() -> void:
	var env
	if world_environment != null:
		env = world_environment
	else:
		env = get_viewport().get_camera_3d()

	_prev_environment = env.environment
	env.environment = environment


func _on_chunk_unloaded() -> void:
	var env
	if world_environment != null:
		env = world_environment
	else:
		env = get_viewport().get_camera_3d()

	env.environment = _prev_environment
