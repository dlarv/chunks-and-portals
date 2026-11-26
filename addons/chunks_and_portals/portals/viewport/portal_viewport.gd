@tool
extends Node3D
class_name PortalViewport

const PortalMaterial := preload("uid://bech1jwwbgeoy")

@export var link: PortalViewport: set = set_link
@export var size: Vector3: set = set_mesh_size
@export_custom(PROPERTY_HINT_LAYERS_3D_RENDER, "") var layers := 2:
	set(val):
		layers = val
		if camera:
			camera.cull_mask = ~layers
		if mesh_instance:
			mesh_instance.layers = layers	
@export var use_chunk_link := true

var viewport: SubViewport
var camera_origin: Node3D
var camera: Camera3D
var relative_player: Marker3D
var mesh_instance: MeshInstance3D
var notifier: VisibleOnScreenNotifier3D

var is_on_screen: bool:
	get:
		return _ignore_notifier or (notifier and notifier.is_on_screen())

var _viewport_texture: ShaderMaterial
var _ignore_notifier := false


func _init(vp:PortalViewport=null) -> void:
	if vp != null:
		link = vp

	_viewport_texture = PortalMaterial.duplicate()

	mesh_instance = MeshInstance3D.new()
	add_child(mesh_instance)
	mesh_instance.layers = layers
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh_instance.extra_cull_margin = 16_384
	mesh_instance.material_override = _viewport_texture

	notifier = VisibleOnScreenNotifier3D.new()
	notifier.layers = layers
	mesh_instance.add_child(notifier)

	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh

	viewport = SubViewport.new()
	add_child(viewport)
	viewport.size = Vector2i(500, 500)

	camera_origin = Node3D.new()
	viewport.add_child(camera_origin)

	camera = Camera3D.new()
	camera_origin.add_child(camera)
	# camera.set_cull_mask_value(layers, false)
	camera.cull_mask = ~layers

	relative_player = Marker3D.new()
	camera_origin.add_child(relative_player)


func _ready() -> void:
	if Engine.is_editor_hint(): return
	camera_origin.global_transform = global_transform

	if link != null:
		set_viewport_texture(link.viewport.get_texture())
	else:
		mesh_instance.hide()

	if use_chunk_link:
		var chunk_link := PortalChunkLink.new()
		add_child(chunk_link)


func _process(delta: float) -> void:
	if Engine.is_editor_hint(): return
	elif not is_on_screen: return
	elif link == null: return

	viewport.size = get_parent().get_viewport().size
	link.camera.transform = get_relative_transform()


func get_relative_transform() -> Transform3D:
	relative_player.global_transform = get_viewport().get_camera_3d().global_transform
	return relative_player.transform


func set_viewport_texture(texture: ViewportTexture) -> void:
	_viewport_texture.set_shader_parameter("viewport_texture", texture)


func set_mesh_size(s: Vector3) -> void:
	size = s
	mesh_instance.mesh.size = size


func set_link(l: PortalViewport) -> void:
	link = l
	if link != null:
		set_viewport_texture(link.viewport.get_texture())


func set_ignore_notifier(hide_notifier: bool) -> void:
	_ignore_notifier = hide_notifier
