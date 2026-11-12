@tool
extends EditorNode3DGizmo

var initial_transform: Transform3D
var initial_value: Variant


func _redraw() -> void:
	clear()
	var portal_1: Portal = get_node_3d()
	var portal_2: Portal = portal_1.link

	_draw_line_to_link(portal_1, portal_2)
	_draw_edit_box(portal_1)
	

func _draw_line_to_link(portal_1: Portal, portal_2: Portal) -> void:
	if portal_2 == null: return
	var lines := PackedVector3Array()
	var end := portal_1.global_transform.inverse() * portal_2.global_position

	lines.push_back(Vector3.ZERO)
	lines.push_back(end)

	add_lines(lines, get_plugin().get_material("twoway", self), true)


func _draw_edit_box(portal: Portal) -> void:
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

	add_lines(lines, get_plugin().get_material("outline", self), true)

	var handles := PackedVector3Array()
	handles.push_back(Vector3(x, 0, 0))
	handles.push_back(Vector3(-x, 0, 0))
	handles.push_back(Vector3(0, y, 0))
	handles.push_back(Vector3(0, -y, 0))
	handles.push_back(Vector3(0, 0, z))
	handles.push_back(Vector3(0, 0, -z))

	add_handles(handles, get_plugin().get_material("handles", self), [])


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
	initial_transform = get_node_3d().global_transform
	initial_value = _get_handle_value(id, secondary)


func _set_handle(id: int, secondary: bool, camera: Camera3D, end_point: Vector2) -> void:
	var ray_from := camera.project_ray_origin(end_point)
	var ray_dir := camera.project_ray_normal(end_point)
	var trans := initial_transform.affine_inverse()
	_box_set_handle(
		trans * ray_from,
		trans * (ray_from + ray_dir * 4096),
		id
	)


func _commit_handle(id: int, secondary: bool, restore: Variant, cancel: bool) -> void:
	var action_name := "Change Box Shape Size"
	var portal := get_node_3d()
	if cancel:
		portal.size = initial_value
		portal.global_position = initial_transform.origin
		return
	var undo_redo := EditorInterface.get_editor_undo_redo()
	undo_redo.create_action(action_name)
	undo_redo.add_do_property(portal, "size", portal.size)
	undo_redo.add_do_property(portal, "global_position", portal.global_position)
	undo_redo.add_undo_property(portal, "size", initial_value)
	undo_redo.add_undo_property(portal, "global_position", initial_transform.origin)
	undo_redo.commit_action()


func _get_handle_value(id: int, secondary: bool) -> Variant:
	var portal := get_node_3d()
	return portal.size


func _box_set_handle(from: Vector3, to: Vector3, id: int) -> void:
	var initial_size := initial_value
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
		portal.global_position = initial_transform.origin
		return
	var box_position: Vector3
	if box_sign > 0:
		pos_end = neg_end + box_size[axis]
	else:
		neg_end = pos_end - box_size[axis]
	
	var offset := Vector3.ZERO
	offset[axis] = (pos_end + neg_end) * 0.5
	portal.global_position = initial_transform * offset


