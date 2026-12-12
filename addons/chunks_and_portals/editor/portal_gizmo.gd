@tool
extends EditorNode3DGizmo


# Edit box outline vars
var box_initial_transform: Transform3D
var box_initial_value: Variant

# Offset indicator vars
var offset_radius := 0.1
var offset_marker: Marker3D
var offset_mesh: Mesh
var offset_collider: TriangleMesh

# Materials
var offset_material: StandardMaterial3D = null
var box_material: StandardMaterial3D = null
var undo_redo: EditorUndoRedoManager = null

var portal: Portal

func _redraw() -> void:
	_init_vars()

	clear()

	portal = get_node_3d()

	_draw_edit_box()
	_draw_offset_indicator()
	

func _init_vars() -> void:
	if offset_material == null:
		offset_material = get_plugin().get_material("offset", self)

		offset_mesh = SphereMesh.new()
		offset_mesh.radius = offset_radius
		offset_mesh.height = offset_radius * 2

		offset_collider = TriangleMesh.new()
		offset_collider.create_from_faces(offset_mesh.get_faces())
	if box_material == null:
		box_material = get_plugin().get_material("outline", self)
	if undo_redo == null:
		undo_redo = EditorInterface.get_editor_undo_redo()


func _draw_edit_box() -> void:
	var x := portal.size.x / 2
	var y := portal.size.y / 2
	var z := portal.size.z / 2

	var a := Vector3(x, y, z)
	var b := Vector3(-x, y, z)
	var c := Vector3(-x, -y, z)
	var d := Vector3(x, -y, z)
	var e := Vector3(x, y, -z)
	var f := Vector3(-x, y, -z)
	var g := Vector3(-x, -y, -z)
	var h := Vector3(x, -y, -z)

	var lines := PackedVector3Array()
	var make_line := func(v1: Vector3, v2: Vector3) -> void:
		lines.push_back(v1)
		lines.push_back(v2)

	make_line.call(a, b)
	make_line.call(b, c)
	make_line.call(c, d)
	make_line.call(d, a)

	make_line.call(e, f)
	make_line.call(f, g)
	make_line.call(g, h)
	make_line.call(h, e)

	make_line.call(a, e)
	make_line.call(b, f)
	make_line.call(c, g)
	make_line.call(d, h)

	add_lines(lines, box_material, true)

	var handles := PackedVector3Array()
	handles.push_back(Vector3(x, 0, 0))
	handles.push_back(Vector3(-x, 0, 0))
	handles.push_back(Vector3(0, y, 0))
	handles.push_back(Vector3(0, -y, 0))
	handles.push_back(Vector3(0, 0, z))
	handles.push_back(Vector3(0, 0, -z))

	add_handles(handles, get_plugin().get_material("handles", self), [])

	if not portal.use_viewport or not portal.detect_forward_face:
		return

	portal.set_size(portal.size)
	add_mesh(portal.plane_mesh, offset_material, Transform3D.IDENTITY)

	# var min_dist := INF
	# var min_axis := 0
	# for axis in len(handles):
	# 	var point := handles[axis]
	# 	var curr_dist := point.distance_to(portal.offset)
	# 	if curr_dist < min_dist:
	# 		min_dist = curr_dist
	# 		min_axis = axis
	#
	# _draw_viewport_mesh(min_axis, handles[min_axis])


func _draw_viewport_mesh(axis: int, pos: Vector3) -> void:
	var size := portal.size
	var trans := Transform3D.IDENTITY

	var mesh := portal.plane_mesh
	if mesh == null:
		mesh = PlaneMesh.new()
	else:
		# Ensure Portal is the only owner of its mesh (i.e. if Portal was duplicated in editor)
		mesh = mesh.duplicate()
	portal.plane_mesh = mesh

	mesh.center_offset = pos

	match axis:
		0,1: # X axis
			mesh.orientation = PlaneMesh.Orientation.FACE_X
			mesh.size = Vector2(size.z, size.y)
			mesh.flip_faces = axis == 1
		2,3: # Y axis
			mesh.orientation = PlaneMesh.Orientation.FACE_Y
			mesh.size = Vector2(size.x, size.z)
			mesh.flip_faces = axis == 3
		4,5: # Z axis
			mesh.orientation = PlaneMesh.Orientation.FACE_Z
			mesh.size = Vector2(size.x, size.y)
			mesh.flip_faces = axis == 5



func _draw_offset_indicator() -> void:
	add_collision_triangles(offset_collider)
	add_mesh(offset_mesh, offset_material, _get_subgizmo_transform(0))
	add_lines([Vector3.ZERO, offset_marker.position], offset_material)


func _get_handle_name(id: int, secondary: bool) -> String:
	match id:
		0,1:
			return "Size X"
		2,3:
			return "Size Y"
		4,5:
			return "Size Z"
		_:
			return ""


func _begin_handle_action(id: int, secondary: bool) -> void:
	box_initial_transform = get_node_3d().global_transform
	box_initial_value = _get_handle_value(id, secondary)


func _set_handle(id: int, secondary: bool, camera: Camera3D, end_point: Vector2) -> void:
	var ray_from := camera.project_ray_origin(end_point)
	var ray_dir := camera.project_ray_normal(end_point)
	var trans := box_initial_transform.affine_inverse()

	_box_set_handle(
		trans * ray_from,
		trans * (ray_from + ray_dir * 4096),
		id
	)


func _commit_handle(id: int, secondary: bool, restore: Variant, cancel: bool) -> void:
	var action_name := "Change Box Shape Size"
	var portal := get_node_3d()
	if cancel:
		portal.size = box_initial_value
		portal.global_position = box_initial_transform.origin
		return
	var undo_redo := EditorInterface.get_editor_undo_redo()
	undo_redo.create_action(action_name)
	undo_redo.add_do_property(portal, "size", portal.size)
	undo_redo.add_do_property(portal, "global_position", portal.global_position)
	undo_redo.add_undo_property(portal, "size", box_initial_value)
	undo_redo.add_undo_property(portal, "global_position", box_initial_transform.origin)
	undo_redo.commit_action()


func _get_handle_value(id: int, secondary: bool) -> Variant:
	var portal := get_node_3d()
	return portal.size


func _box_set_handle(from: Vector3, to: Vector3, id: int) -> void:
	var initial_size := box_initial_value
	var portal := get_node_3d()
	var axis := int(id / 2)
	var box_sign := int(id % 2 * -2 + 1)

	var neg_end: float = initial_size[axis] * -0.5
	var pos_end: float = initial_size[axis] * 0.5
	var axis_segment = Vector3.ZERO
	axis_segment[axis] = 1 

	var points := Geometry3D.get_closest_points_between_segments(
		axis_segment * 4096, 
		axis_segment * -4096,
		from,
		to
	)

	var box_size := initial_size
	if Input.is_key_pressed(Key.KEY_ALT):
		box_size[axis] = points[0][axis] * box_sign * 2
	else:
		box_size[axis] = points[0][axis] - neg_end if box_sign > 0 else pos_end - points[0][axis]

	if EditorInterface.is_node_3d_snap_enabled():
		box_size[axis] = snappedf(box_size[axis], EditorInterface.get_node_3d_translate_snap())
	box_size[axis] = max(box_size[axis], 0.001)
	portal.size = box_size

	# Calculate position
	if Input.is_key_pressed(Key.KEY_ALT):
		portal.global_position = box_initial_transform.origin
		return
	var box_position: Vector3
	if box_sign > 0:
		pos_end = neg_end + box_size[axis]
	else:
		neg_end = pos_end - box_size[axis]
	
	var offset := Vector3.ZERO
	offset[axis] = (pos_end + neg_end) * 0.5
	portal.global_position = box_initial_transform * offset


func _get_subgizmo_transform(id: int) -> Transform3D:
	if offset_marker == null:
		offset_marker = Marker3D.new()
		get_node_3d().add_child(offset_marker)
		offset_marker.position = get_node_3d().offset
	
	offset_marker.position = get_node_3d().offset
	return offset_marker.transform


func _set_subgizmo_transform(id: int, transform: Transform3D) -> void:
	var portal := get_node_3d()
	offset_marker.transform = transform
	portal.offset = offset_marker.position


func _subgizmos_intersect_ray(camera: Camera3D, point: Vector2) -> int:
	var trans := offset_marker.global_transform.affine_inverse()
	var ray_from := camera.project_ray_origin(point)
	var ray_dir :=camera.project_ray_normal(point)

	var to := trans * (ray_from + ray_dir * 4096)
	var cam := trans * camera.global_position
	var intersection := offset_collider.intersect_ray(cam, to)

	if intersection.has("position"):
		return 0
	return -1
	

func _commit_subgizmos(ids: PackedInt32Array, restores: Array[Transform3D], cancel: bool) -> void:
	var action_name := "Set Offset"
	var portal := get_node_3d()
	if cancel:
		offset_marker.transform = restores[0]
		portal.offset = offset_marker.position
		return

	undo_redo.create_action(action_name)
	undo_redo.add_do_method(self, "_set_subgizmo_transform", 0, _get_subgizmo_transform(0))
	undo_redo.add_undo_method(self, "_set_subgizmo_transform", 0, restores[0])
	undo_redo.commit_action()


