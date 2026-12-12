@tool
extends Node3D
class_name PortalViewport

const PortalMaterial := preload("uid://bech1jwwbgeoy")

@export var link: PortalViewport: set = set_link
@export var size: Vector3 
## If left null, MeshInstance3D will be created at runtime.
@export var mesh_instance: MeshInstance3D
@export_custom(PROPERTY_HINT_LAYERS_3D_RENDER, "") var layers := 2:
	set(val):
		layers = val
		if camera:
			camera.cull_mask = ~layers
		if mesh_instance:
			mesh_instance.layers = layers	
@export var use_chunk_link := true
@export var use_notifier := true

var viewport: SubViewport
var camera_origin: Node3D
var camera: Camera3D
var relative_player: Marker3D
var notifier: VisibleOnScreenNotifier3D
var disabled := false

var is_on_screen: bool:
	get:
		return not use_notifier or _ignore_notifier or (notifier and notifier.is_on_screen())

var _viewport_texture: ShaderMaterial
var _ignore_notifier := false


func _init(mesh_instance_override:MeshInstance3D=null) -> void:
	_viewport_texture = PortalMaterial.duplicate()

	notifier = VisibleOnScreenNotifier3D.new()
	notifier.layers = layers

	viewport = SubViewport.new()
	add_child(viewport)
	viewport.size = Vector2i(500, 500)

	camera_origin = Node3D.new()
	viewport.add_child(camera_origin)

	camera = Camera3D.new()
	camera_origin.add_child(camera)
	camera.cull_mask = ~layers

	relative_player = Marker3D.new()
	camera_origin.add_child(relative_player)

	if mesh_instance_override != null:
		mesh_instance = mesh_instance_override
		add_child(mesh_instance)


func _enter_tree() -> void:
	if mesh_instance == null:
		mesh_instance = MeshInstance3D.new()
		add_child(mesh_instance)

	if notifier.get_parent() == null:
		mesh_instance.add_child(notifier)


func _ready() -> void:
	if Engine.is_editor_hint(): return
	camera_origin.global_transform = global_transform

	# Complete init for MeshInstance3D
	if mesh_instance.mesh == null:
		mesh_instance.mesh = BoxMesh.new()
		mesh_instance.mesh.size = size

	mesh_instance.material_override = _viewport_texture
	mesh_instance.layers = layers
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh_instance.extra_cull_margin = 16_384

	# Connect to link
	if link != null:
		set_viewport_texture(link.viewport.get_texture())
	else:
		mesh_instance.hide()

	# In ready instead of in constructor so that Portal can set this value after instantiation.
	if use_chunk_link:
		var chunk_link := PortalChunkLink.new()
		add_child(chunk_link)


func _process(_delta: float) -> void:
	if Engine.is_editor_hint(): return
	elif disabled: return
	elif not is_on_screen: return
	elif link == null: return

	viewport.size = get_parent().get_viewport().size
	link.camera.transform = get_relative_transform()


func get_relative_transform() -> Transform3D:
	relative_player.global_transform = get_viewport().get_camera_3d().global_transform
	return relative_player.transform


func set_viewport_texture(texture: ViewportTexture) -> void:
	_viewport_texture.set_shader_parameter("viewport_texture", texture)


func set_link(l: PortalViewport) -> void:
	link = l
	if link != null:
		set_viewport_texture(link.viewport.get_texture())


func set_ignore_notifier(hide_notifier: bool) -> void:
	_ignore_notifier = hide_notifier
