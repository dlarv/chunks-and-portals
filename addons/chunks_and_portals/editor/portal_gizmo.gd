@tool
extends EditorNode3DGizmo


func _redraw() -> void:
	clear()
	var portal_1: Portal = get_node_3d()
	var portal_2: Portal = portal_1.link

	_draw_line_to_link(portal_1, portal_2)
	# _draw_edit_box(portal_1)
	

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


func _set_handle(id: int, secondary: bool, camera: Camera3D, end_point: Vector2) -> void:
	var portal := get_node_3d()
	var origin := portal.position
	var start_point := camera.unproject_position(portal.global_transform * _get_handle_value(id, secondary))
	var axis := int(id / 2)

	var drag_direction := start_point.direction_to(end_point)
	var v_delta := camera.basis.y * drag_direction.y
	var h_delta := camera.basis.x * drag_direction.x

	_recalc_axis(axis, end_point - start_point, camera)


func _get_drag_dir(start_point:Vector2, end_point:Vector2, camera: Camera3D) -> Vector3:
	var start := camera.project_position(start_point, 1)
	var end := camera.project_position(end_point, 1)
	# print("%.2f, %.2f" % [start.z, end.z])
	return start.direction_to(end)


func _recalc_axis(axis: int, dir: Vector2, camera: Camera3D) -> void:
	# Amount to adjust portal.size 
	var length := dir.length()
	var dot: float
	var portal := get_node_3d()

	# TODO: get direction to move portal.size
	match axis:
		0:
			dot = camera.basis.x.dot(portal.basis.x)
		1:
			dot = camera.basis.y.dot(portal.basis.y)
		2:
			dot = camera.basis.z.dot(portal.basis.z)



func _commit_handle(id: int, secondary: bool, restore: Variant, cancel: bool) -> void:
	# UndoRedo logic
	pass


func _get_handle_value(id: int, secondary: bool) -> Variant:
	var portal := get_node_3d()

	match id:
		0:
			return Vector3(portal.size.x, 0, 0)
		1:
			return Vector3(-portal.size.x, 0, 0)
		2:
			return Vector3(0, portal.size.y, 0)
		3:
			return Vector3(0, -portal.size.y, 0)
		4:
			return Vector3(0, 0, portal.size.z)
		5,_:
			return Vector3(0, 0, -portal.size.z)


