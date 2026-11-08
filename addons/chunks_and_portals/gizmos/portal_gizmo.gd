extends EditorNode3DGizmoPlugin

# Change size of PortalViewport, similar to CollisionShape gizmo
# Draw line between linked portals
# Toggle allowing user to change size of both linked portals
# Show which direction displacer is facing

func _has_gizmo(for_node_3d: Node3D) -> bool:
	return for_node_3d is Portal
