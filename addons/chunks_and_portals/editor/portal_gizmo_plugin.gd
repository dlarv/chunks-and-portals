extends EditorNode3DGizmoPlugin
# Change size of PortalViewport, similar to CollisionShape gizmo
# Draw line between linked portals
# Toggle allowing user to change size of both linked portals

const PortalGizmo := preload("uid://cdub7paaq7tol")

func _init():
	create_material("twoway", Color(1, 1, 0))
	create_material("oneway", Color(1, .5, 0))
	create_material("outline", Color(0, 1, 1))
	create_material("offset", Color(0, .5, .5))
	create_handle_material("handles")


func _has_gizmo(for_node_3d: Node3D) -> bool:
	return for_node_3d is Portal


func _get_gizmo_name() -> String:
	return "Portal"


func _create_gizmo(node):
	if node is Portal:
		var gizmo := PortalGizmo.new()
		return gizmo
	return null


func _get_priority() -> int:
	return 5
