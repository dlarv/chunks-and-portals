@tool
extends EditorPlugin

const PortalScene := preload("uid://cloey3ejfoacx")
const PortalIcon := preload("uid://dmd8btr43yjc3")

const PortalGizmo := preload("uid://c7i3eifdpdlfa")

var portal_gizmo = PortalGizmo.new()


func _enable_plugin() -> void:
	print("Chunks and portals addon enabled")


func _disable_plugin() -> void:
	print("Chunks and portals addon disabled")


func _enter_tree() -> void:
	add_custom_type("Portal", "Node3D", PortalScene, PortalIcon)

	add_node_3d_gizmo_plugin(portal_gizmo)


func _exit_tree() -> void:
	remove_custom_type("Portal")
	remove_node_3d_gizmo_plugin(portal_gizmo)
