@tool
extends EditorPlugin

const PortalScene := preload("uid://cloey3ejfoacx")
const PortalIcon := preload("uid://dmd8btr43yjc3")
const DisplacerScene := preload("uid://bjsp80mugdu6f")
const DisplacerIcon := preload("uid://dntpu0sw4flgk")
const ViewportScene := preload("uid://d1pcl0jv7fbgb")
const ViewportIcon := preload("uid://bb1lpt70iikmd")
const ChunkScene := preload("uid://x3emedrum2yi")
const ChunkIcon := preload("uid://dc8sglxkxwtvv")
const ChunkLinkScene := preload("uid://gv0frurg1fls")
const ChunkLinkIcon := preload("uid://bwam3wc35b8px")
const ChunkResetScene := preload("uid://deetmx35qg6le")
const ChunkResetIcon := preload("uid://c46i334vy23x2")
const TargetedLoaderScene := preload("uid://did1xblmi80dw")
const TargetedLoaderIcon := preload("uid://y1uchqvajikw")
const PortalLinkScene := preload("uid://r0clgpuac6rn")
const PortalLinkIcon := preload("uid://by443klv3l2s1")
const EnvironmentScene := preload("uid://chg54a0ew11s5")
const EnvironmentIcon := preload("uid://dvb1jvq065gb0")
const PortalGizmo := preload("uid://c7i3eifdpdlfa")
const ConnectorGizmo:= preload("uid://co6o54qxfytx1")
# const Toolbar := preload("uid://d0s4pshmymsdu")

const CUSTOM_SETTING_ROOT_PATH := "chunks_and_portals"
const CUSTOM_SETTING_ORDER_OFFSET := 1000

var portal_gizmo = PortalGizmo.new()
var connector_gizmo = ConnectorGizmo.new()
# var toolbar = Toolbar.instantiate()


func _enable_plugin() -> void:
	print("Chunks and portals addon enabled")


func _disable_plugin() -> void:
	print("Chunks and portals addon disabled")


func _enter_tree() -> void:
	add_custom_type("Portal", "Node3D", PortalScene, PortalIcon)
	add_custom_type("PortalDisplacer", "Node3D", DisplacerScene, DisplacerIcon)
	add_custom_type("PortalViewport", "Node3D", ViewportScene, ViewportIcon)
	add_custom_type("Chunk3D", "Area3D", ChunkScene, ChunkIcon)
	add_custom_type("ChunkLink", "Node", ChunkLinkScene, ChunkLinkIcon)
	add_custom_type("ChunkStateReset", "Node", ChunkResetScene, ChunkResetIcon)
	add_custom_type("TargetedLoader", "Node", TargetedLoaderScene, TargetedLoaderIcon)
	add_custom_type("PortalChunkLink", "Node", PortalLinkScene, PortalLinkIcon)
	add_custom_type("ChunkEnvironment", "Node", EnvironmentScene, EnvironmentIcon)

	add_node_3d_gizmo_plugin(portal_gizmo)
	add_node_3d_gizmo_plugin(connector_gizmo)
	# add_control_to_container(CONTAINER_SPATIAL_EDITOR_MENU, toolbar)
	# toolbar.portal_gizmo = portal_gizmo

	_create_settings()




func _exit_tree() -> void:
	remove_custom_type("Portal")
	remove_custom_type("PortalDisplacer")
	remove_custom_type("PortalViewport")
	remove_custom_type("Chunk3D")
	remove_custom_type("ChunkLink")
	remove_custom_type("ChunkReset")
	remove_custom_type("TargetedLoader")
	remove_custom_type("PortalChunkLink")
	remove_custom_type("ChunkEnvironment")

	remove_node_3d_gizmo_plugin(portal_gizmo)
	remove_node_3d_gizmo_plugin(connector_gizmo)
	# remove_control_from_container(CONTAINER_SPATIAL_EDITOR_MENU, toolbar)
	# toolbar.queue_free()


func _create_settings() -> void:
	var setting_path := add_custom_setting("global_chunk_settings", "unload_mode", 0)
	var prop_info := {
		"name": setting_path,
		"type": TYPE_INT,
		"hint": PROPERTY_HINT_ENUM,
		"hint_string": ",".join(ChunkScene.ChunkState.keys())
	}
	ProjectSettings.add_property_info(prop_info)
	ProjectSettings.set_order(setting_path, CUSTOM_SETTING_ORDER_OFFSET)

	setting_path = add_custom_setting("global_chunk_settings", "transient_1_layers", 256)
	prop_info = {
		"name": setting_path,
		"type": TYPE_INT,
		"hint": PROPERTY_HINT_LAYERS_3D_PHYSICS,
	}
	ProjectSettings.add_property_info(prop_info)
	ProjectSettings.set_order(setting_path, CUSTOM_SETTING_ORDER_OFFSET + 1)

	setting_path = add_custom_setting("global_chunk_settings", "transient_2_layers", 512)
	prop_info = {
		"name": setting_path,
		"type": TYPE_INT,
		"hint": PROPERTY_HINT_LAYERS_3D_PHYSICS,
	}
	ProjectSettings.add_property_info(prop_info)
	ProjectSettings.set_order(setting_path, CUSTOM_SETTING_ORDER_OFFSET + 2)

	setting_path = add_custom_setting("global_chunk_settings", "limited_visual_layers", 2)
	prop_info = {
		"name": setting_path,
		"type": TYPE_INT,
		"hint": PROPERTY_HINT_LAYERS_3D_RENDER,
	}
	ProjectSettings.add_property_info(prop_info)
	ProjectSettings.set_order(setting_path, CUSTOM_SETTING_ORDER_OFFSET + 3)

	setting_path = add_custom_setting("global_chunk_settings", "limited_visual_mask", 1)
	prop_info = {
		"name": setting_path,
		"type": TYPE_INT,
		"hint": PROPERTY_HINT_LAYERS_3D_RENDER,
	}
	ProjectSettings.add_property_info(prop_info)
	ProjectSettings.set_order(setting_path, CUSTOM_SETTING_ORDER_OFFSET + 4)


func add_custom_setting(subcategory: String, setting_name: String, value: Variant, restart:=false) -> String:
	var path := "%s/%s/%s" % [CUSTOM_SETTING_ROOT_PATH, subcategory, setting_name]
	
	if not ProjectSettings.has_setting(path): 
		ProjectSettings.set_setting(path, value)

	ProjectSettings.set_initial_value(path, value)
	ProjectSettings.set_restart_if_changed(path, restart)

	return path
