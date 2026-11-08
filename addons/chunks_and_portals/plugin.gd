@tool
extends EditorPlugin

const PortalScene := preload("uid://cloey3ejfoacx")
const PortalIcon := preload("uid://dmd8btr43yjc3")
const PortalGizmo := preload("uid://c7i3eifdpdlfa")
const DisplacerScene := preload("uid://bjsp80mugdu6f")
const DisplacerIcon := preload("uid://dntpu0sw4flgk")
const ViewportScene := preload("uid://d1pcl0jv7fbgb")
const ViewportIcon := preload("uid://bb1lpt70iikmd")

const CUSTOM_SETTING_ROOT_PATH := "custom"

var portal_gizmo = PortalGizmo.new()


func _enable_plugin() -> void:
	print("Chunks and portals addon enabled")


func _disable_plugin() -> void:
	print("Chunks and portals addon disabled")


func _enter_tree() -> void:
	add_custom_type("Portal", "Node3D", PortalScene, PortalIcon)
	add_custom_type("PortalDisplacer", "Node3D", DisplacerScene, DisplacerIcon)
	add_custom_type("PortalViewport", "Node3D", ViewportScene, ViewportIcon)

	add_node_3d_gizmo_plugin(portal_gizmo)


func _exit_tree() -> void:
	remove_custom_type("Portal")
	remove_custom_type("PortalDisplacer")
	remove_custom_type("PortalViewport")
	remove_node_3d_gizmo_plugin(portal_gizmo)


func add_custom_setting(subcategory: String, name: String, value: Variant, initial_value=null, restart:=false) -> void:
	var path := "%s/%s/%s" % [CUSTOM_SETTING_ROOT_PATH, subcategory, name]
	
	if not ProjectSettings.has_setting(path): 
		ProjectSettings.set_setting(path, value)

		if initial_value != null:
			ProjectSettings.set_initial_value(path, initial_value)
		else:
			ProjectSettings.set_initial_value(path, value)

	ProjectSettings.set_restart_if_changed(path, restart)
