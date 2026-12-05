@tool
extends Area3D
class_name ProximityLoader
## Loads MapChunks (or similar objects) based on proximity to self.
##
## To be used in conjunction with MapChunks.

const LOADER_LAYERS_PATH := Chunk3D.SETTINGS_PATH + "map_loader_layers"
const SHAPE_PATH :=  "chunks_and_portals/chunk_submodules/proximity_loader_shape"

@export var shape: Shape3D = ProjectSettings.get_setting(SHAPE_PATH)
@export_flags_3d_physics var loader_layers: int = ProjectSettings.get_setting(LOADER_LAYERS_PATH, 1024)

var collider: CollisionShape3D


func _init() -> void:
	collider = CollisionShape3D.new()
	add_child(collider)


func _enter_tree() -> void:
	if Engine.is_editor_hint(): return
	collision_layer |= loader_layers
	collider.shape = shape
