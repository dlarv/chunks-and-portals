@tool
extends Node3D
class_name Portal
## Container class for PortalDisplacer and PortalViewport. Provides tools and gizmos for easier editing.

signal offset_updated(new_offset: Vector3)
signal link_updated(link: Portal)

@export var link: Portal:
	set(val):
		link = val
		link_updated.emit(val)
@export var size: Vector3

@export_group("Viewport")
@export_custom(PROPERTY_HINT_GROUP_ENABLE, "") var use_viewport := true
@export_custom(PROPERTY_HINT_LAYERS_3D_RENDER, "") var viewport_render_layers := 2
@export var mesh_instance: MeshInstance3D
@export var use_chunk_link := true
## If true, face of collider closest to offset will be turned into a PlaneMesh and fed to viewport.
@export var detect_forward_face := true:
	set(val):
		detect_forward_face = val
		if val:
			plane_mesh = PlaneMesh.new()
		else:
			plane_mesh = null
@export_storage var plane_mesh: PlaneMesh = null
## Whether to use an VisibilityNotifier3D node inside viewport to disable portal.
@export var use_notifier := true

@export_group("Displacer")
@export_custom(PROPERTY_HINT_GROUP_ENABLE, "") var use_displacer := true
@export var exit_override: Marker3D
@export_flags_3d_physics var displacer_mask_layers := 2
@export var offset: Vector3:
	set(val):
		offset = val
		set_offset(val, true)
	get:
		return _offset

var viewport: PortalViewport
var displacer: PortalDisplacer
var was_initialized := false

var _searched_for_components := false
var _offset: Vector3

func _enter_tree() -> void:
	if Engine.is_editor_hint(): return

	if was_initialized: return

	if link and (use_viewport or link.use_viewport):
		init_viewport()
		link.init_viewport()
	if use_displacer or (link and link.use_displacer):
		init_displacer()
		if link != null:
			link.init_displacer()

	was_initialized = true
	if link:
		link.was_initialized = true


func init_viewport() -> void:
	viewport = get_portal_viewport()
	viewport.link = link.get_portal_viewport()
	viewport.size = size
	viewport.layers = viewport_render_layers
	viewport.use_chunk_link = use_chunk_link
	viewport.use_notifier = use_notifier


func init_displacer() -> void:
	displacer = get_portal_displacer()

	if link != null:
		displacer.link = link.get_portal_displacer()
	elif exit_override != null:
		displacer.exit_override = exit_override

	var shape := BoxShape3D.new()
	shape.size = size
	displacer.shape = shape
	displacer.offset = offset


func get_portal_viewport() -> PortalViewport:
	if viewport != null:
		return viewport

	if not _searched_for_components:
		_find_components()
		if viewport != null:
			return viewport
	
	if plane_mesh != null:
		if mesh_instance == null:
			mesh_instance = MeshInstance3D.new()
		mesh_instance.mesh = plane_mesh
	
	viewport = PortalViewport.new(mesh_instance)
	add_child(viewport)

	return viewport


func get_portal_displacer() -> PortalDisplacer:
	if displacer != null:
		return displacer

	if not _searched_for_components:
		_find_components()
		if displacer != null:
			return displacer
	
	displacer = PortalDisplacer.new()
	displacer.collision_mask = displacer_mask_layers
	add_child(displacer)

	return displacer


func _find_components() -> void:
	for child in get_children():
		if child is PortalViewport:
			viewport = child
			if Engine.is_editor_hint():
				print("Found PortalViewport")
		if child is PortalDisplacer:
			displacer = child
			if Engine.is_editor_hint():
				print("Found PortalDisplacer")

	_searched_for_components = true


func get_exit_position() -> Vector3:
	if link:
		return link.global_position
	elif exit_override:
		return exit_override.global_position
	else:
		return Vector3.ZERO


func is_two_way() -> bool:
	return link and link.link == self


func set_offset(val: Vector3, update_link: bool) -> void:
	_offset = val
	if link and update_link:
		link.set_offset(-val, false)

