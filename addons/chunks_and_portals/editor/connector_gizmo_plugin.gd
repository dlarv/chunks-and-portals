extends EditorNode3DGizmoPlugin
# Change size of PortalViewport, similar to CollisionShape gizmo
# Draw line between linked portals
# Toggle allowing user to change size of both linked portals

var portals = []

func _init():
	create_material("twoway", Color(1, 1, 0))
	create_material("oneway", Color(1, .5, 0))


func _redraw(gizmo: EditorNode3DGizmo) -> void:
	gizmo.clear()

	var manager := gizmo.get_node_3d()
	var trans := manager.global_transform.affine_inverse()
	var oneway: PackedVector3Array = []
	var twoway: PackedVector3Array = []

	for portal in portals:
		var start: Vector3 = trans * portal.global_position
		var end: Vector3 = trans * portal.get_exit_position()

		if portal.is_two_way():
			twoway.push_back(start)
			twoway.push_back(end)
		else:
			oneway.push_back(start)
			oneway.push_back(end)

	gizmo.add_lines(twoway, get_material("twoway", gizmo))
	gizmo.add_lines(oneway, get_material("oneway", gizmo))


func _has_gizmo(node: Node3D) -> bool:
	var root := node.get_tree().edited_scene_root
	if root != node: return false

	portals = root.find_children("", "Portal", true, false)
	return true


func _get_gizmo_name() -> String:
	return "Portal Connectors"


func _get_priority() -> int:
	return 5


func _draw_line_to_link(gizmo: EditorNode3DGizmo) -> void:
	var portal: Portal = gizmo.get_node_3d()
	var lines := PackedVector3Array()
	var end := portal.global_transform.inverse() * portal.get_exit_position()

	lines.push_back(Vector3.ZERO)
	lines.push_back(end)

	var material = get_material("twoway" if portal.is_two_way() else "oneway", gizmo)
	gizmo.add_lines(lines, material, true)
