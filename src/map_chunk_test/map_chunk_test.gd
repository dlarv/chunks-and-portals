extends Node3D

const MapChunk := preload("uid://dg5rvf6mm2j6p")

const CHUNK_SIZE := 10.0

@export var size := Vector2i(10, 10)


func _enter_tree() -> void:
	for x in size.x:
		for y in size.y:
			var chunk := MapChunk.instantiate()
			add_child(chunk)
			chunk.position = Vector3(x, 0, y) * CHUNK_SIZE
