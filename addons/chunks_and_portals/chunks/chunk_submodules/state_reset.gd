extends Node
class_name ChunkStateReset
## Returns targeted objects to their initial transforms when targeted Chunk is reset

const ChunkSubState := Chunk3D.ChunkSubState

@export var entities: Array[Node3D]
@export var chunk: Chunk3D

var _initial_transforms: Array[Transform3D]


func _ready() -> void:
	if chunk == null:
		if get_parent() is Chunk3D:
			chunk = get_parent()
		else:
			push_warning("ChunkStateReset(%s) has no target chunk declared" % get_path())
			return

	chunk.ignore_object(self)
	
	# chunk.body_entered_chunk.connect(_on_body_entered_chunk)
	chunk.body_exited_chunk.connect(_on_body_exited_chunk)

	for entity in entities:
		_initial_transforms.append(entity.global_transform)


func _on_body_exited_chunk(body: Node3D, physics_state: ChunkSubState, visual_state: ChunkSubState) -> void:
	if physics_state != ChunkSubState.NONE:
		return

	for i in len(entities):
		entities[i].global_transform = _initial_transforms[i]
