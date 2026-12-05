@tool
extends Area3D
class_name ProximityLoader
## Loads MapChunks (or similar objects) based on proximity to self.
##
## To be used in conjunction with MapChunks.

const LOADER_LAYERS_PATH := Chunk3D.SETTINGS_PATH + "map_loader_layers"
const BASE_PATH :=  "chunks_and_portals/chunk_submodules/"

@export_storage var shape: Shape3D = null
@export_storage var loader_layers := -1

var collider: CollisionShape3D


func _init() -> void:
	collider = CollisionShape3D.new()
	add_child(collider)


func _enter_tree() -> void:
	if Engine.is_editor_hint(): return

	if loader_layers == -1:
		loader_layers = ProjectSettings.get_setting(LOADER_LAYERS_PATH, 1024)

	collision_layer |= loader_layers

	if shape == null:
		shape = _create_shape_from_settings()
	collider.shape = shape


static func _create_shape_from_settings() -> Shape3D:
	var type: String = ProjectSettings.get_setting(BASE_PATH + "proximity_loader_shape")
	var radius: float = ProjectSettings.get_setting(BASE_PATH + "proximity_loader_radius")
	var output: Shape3D

	match type:
		"SPHERE":
			output = SphereShape3D.new()
			output.radius = radius
		"BOX":
			output = BoxShape3D.new()
			output.size = Vector3.ONE * radius * 2
	return output

