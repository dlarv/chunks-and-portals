@tool
extends Node3D
class_name Portal
## Container class for PortalDisplacer and PortalViewport. Provides tools and gizmos for easier editing.

signal link_updated(link: Portal)
signal displacer_activated

@export var link: Portal:
	set(val):
		link = val
		link_updated.emit(val)
@export var size: Vector3: set = set_size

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
	displacer.activated.connect(func(): displacer_activated.emit())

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


func set_disabled(val: bool) -> void:
	displacer.disabled = val
	viewport.disabled = val


func set_size(val: Vector3) -> void:
	size = val

	if displacer:
		if displacer.shape == null:
			displacer.shape = BoxShape3D.new()
		displacer.shape.size = val
	
	if not viewport:
		return

	if not detect_forward_face:
		viewport.size = val
		return


	var x := size.x / 2
	var y := size.y / 2
	var z := size.z / 2

	var min_dist := INF
	var min_axis := 0
	var handles: Array[Vector3] = [
		Vector3(x, 0, 0),
		Vector3(-x, 0, 0),
		Vector3(0, y, 0),
		Vector3(0, -y, 0),
		Vector3(0, 0, z),
		Vector3(0, 0, -z),
	]

	for axis in len(handles):
		var point := handles[axis]
		var curr_dist := point.distance_to(offset)
		if curr_dist < min_dist:
			min_dist = curr_dist
			min_axis = axis

	if plane_mesh == null:
		plane_mesh = PlaneMesh.new()
	else:
		# Ensure Portal is the only owner of its mesh (i.e. if Portal was duplicated in editor)
		plane_mesh = plane_mesh.duplicate()

	if mesh_instance != null:
		mesh_instance.mesh = plane_mesh

	plane_mesh.center_offset = handles[min_axis]

	match min_axis:
		0,1: # X axis
			plane_mesh.orientation = PlaneMesh.Orientation.FACE_X
			plane_mesh.size = Vector2(size.z, size.y)
			plane_mesh.flip_faces = min_axis == 1
		2,3: # Y axis
			plane_mesh.orientation = PlaneMesh.Orientation.FACE_Y
			plane_mesh.size = Vector2(size.x, size.z)
			plane_mesh.flip_faces = min_axis == 3
		4,5: # Z axis
			plane_mesh.orientation = PlaneMesh.Orientation.FACE_Z
			plane_mesh.size = Vector2(size.x, size.y)
			plane_mesh.flip_faces = min_axis == 5
