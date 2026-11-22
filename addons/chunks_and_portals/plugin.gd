@tool
extends EditorPlugin

const PortalScene := preload("uid://cloey3ejfoacx")
const PortalIcon := preload("uid://dmd8btr43yjc3")
const DisplacerScene := preload("uid://bjsp80mugdu6f")
const DisplacerIcon := preload("uid://dntpu0sw4flgk")
const ViewportScene := preload("uid://d1pcl0jv7fbgb")
const ViewportIcon := preload("uid://bb1lpt70iikmd")
const PortalGizmo := preload("uid://c7i3eifdpdlfa")
const ConnectorGizmo:= preload("uid://co6o54qxfytx1")
const Toolbar := preload("uid://d0s4pshmymsdu")


var portal_gizmo = PortalGizmo.new()
var connector_gizmo = ConnectorGizmo.new()
var toolbar = Toolbar.instantiate()


func _enable_plugin() -> void:
	print("Chunks and portals addon enabled")


func _disable_plugin() -> void:
	print("Chunks and portals addon disabled")


func _enter_tree() -> void:
	add_custom_type("Portal", "Node3D", PortalScene, PortalIcon)
	add_custom_type("PortalDisplacer", "Node3D", DisplacerScene, DisplacerIcon)
	add_custom_type("PortalViewport", "Node3D", ViewportScene, ViewportIcon)

	add_node_3d_gizmo_plugin(portal_gizmo)
	add_node_3d_gizmo_plugin(connector_gizmo)
	add_control_to_container(CONTAINER_SPATIAL_EDITOR_MENU, toolbar)
	# toolbar.portal_gizmo = portal_gizmo


func _exit_tree() -> void:
	remove_custom_type("Portal")
	remove_custom_type("PortalDisplacer")
	remove_custom_type("PortalViewport")

	remove_node_3d_gizmo_plugin(portal_gizmo)
	remove_node_3d_gizmo_plugin(connector_gizmo)
	# remove_control_from_container(CONTAINER_SPATIAL_EDITOR_MENU, toolbar)
	# toolbar.queue_free()


