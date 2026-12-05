@tool
extends Chunk3D
class_name MapChunk3D
## A Chunk loaded based on proximity to the player.
##
## Intended to be the building block for a map, where all chunks are contiguous and loaded based on distance from player.

@export_storage var loader_layers := -1

var is_in_radius := false


func setup() -> void:
	super.setup()

	if loader_layers == -1:
		loader_layers = ProjectSettings.get_setting(SETTINGS_PATH + "map_loader_layers", 1024)
	collision_mask |= loader_layers

	if not area_entered.is_connected(_on_loader_entered):
		area_entered.connect(_on_loader_entered)
	if not area_exited.is_connected(_on_loader_exited):
		area_exited.connect(_on_loader_exited)


func _on_loader_entered(area: Area3D) -> void:
	if loader_layers & area.collision_layer:
		partially_load()
		is_in_radius = true


func _on_loader_exited(area: Area3D) -> void:
	if loader_layers & area.collision_layer:
		unload()
		is_in_radius = false


func _on_chunk_entered(body: Node3D) -> void:
	fully_load()
	body_entered_chunk.emit(body, current_state)


func _on_chunk_exited(body: Node3D) -> void:
	body_exited_chunk.emit(body, current_state)
