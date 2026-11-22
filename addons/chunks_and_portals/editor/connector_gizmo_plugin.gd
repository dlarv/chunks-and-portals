extends EditorNode3DGizmoPlugin
# Change size of PortalViewport, similar to CollisionShape gizmo
# Draw line between linked portals
# Toggle allowing user to change size of both linked portals

var portals = []
var focused_gizmo = null
var timer
var undo_redo
var editor_selection

func _init():
	create_material("twoway", Color(1, 1, 0))
	create_material("oneway", Color(1, .5, 0))

	editor_selection = EditorInterface.get_selection()
	undo_redo = EditorInterface.get_editor_undo_redo()
	if not undo_redo.version_changed.is_connected(_on_force_redraw):
		undo_redo.version_changed.connect(_on_force_redraw)
	if not undo_redo.history_changed.is_connected(_on_force_redraw):
		undo_redo.history_changed.connect(_on_force_redraw)


func _redraw(gizmo: EditorNode3DGizmo) -> void:
	gizmo.clear()

	if focused_gizmo == null:
		focused_gizmo = gizmo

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
	focused_gizmo = null

	if timer != null:
		timer.queue_free()

	timer = Timer.new()
	timer.one_shot = false
	timer.autostart = true
	# timer.timeout.connect(_on_force_redraw)
	# EditorInterface.get_edited_scene_root().add_child(timer)
	# timer.start()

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


func _on_force_redraw() -> void:
	if not focused_gizmo: return
	var edited_portal := false
	for obj in editor_selection.get_transformable_selected_nodes():
		if obj is Portal:
			edited_portal = true
			break
	if edited_portal:
		_redraw(focused_gizmo)
