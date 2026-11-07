extends MeshInstance3D
class_name PortalViewport


# Links to another portal_viewport
# Get player's camera's transform

@export var link: PortalViewport

@onready var viewport: SubViewport = $SubViewport
@onready var camera_origin: Node3D = %CameraOrigin
@onready var camera: Camera3D = %Camera3D
@onready var relative_player: Marker3D = %RelativePlayer


func _enter_tree() -> void:
	pass


func _ready() -> void:
	camera_origin.global_transform = global_transform

	link.set_viewport_texture(viewport.get_texture())


func _process(delta: float) -> void:
	viewport.size = get_parent().get_viewport().size
	camera.transform = link.get_relative_transform()


func get_relative_transform() -> Transform3D:
	relative_player.global_transform = get_viewport().get_camera_3d().global_transform
	return relative_player.transform


func set_viewport_texture(texture: ViewportTexture) -> void:
	# var texture := ViewportTexture.new()
	# texture.viewport_path = other_viewport.get_path()
	material_override.set_shader_parameter("viewport_texture", texture)
