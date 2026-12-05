

const CUSTOM_SETTING_ROOT_PATH := "chunks_and_portals"

var subcategory: String
var offset: int = 9000

func create_settings() -> void:
	var chunk_states := ",".join(Chunk3D.ChunkState.keys())

	subcategory = "global_chunk_settings"
	add_custom_setting("unload_mode", Chunk3D.ChunkState.LOAD_FULLY, TYPE_INT, PROPERTY_HINT_ENUM, chunk_states)
	add_custom_setting("transient_1_layers", 256, TYPE_INT, PROPERTY_HINT_LAYERS_3D_PHYSICS)
	add_custom_setting("transient_2_layers", 512, TYPE_INT, PROPERTY_HINT_LAYERS_3D_PHYSICS)
	add_custom_setting("limited_visual_layers", 2, TYPE_INT, PROPERTY_HINT_LAYERS_3D_RENDER)
	add_custom_setting("limited_visual_mask", 1, TYPE_INT, PROPERTY_HINT_LAYERS_3D_RENDER)
	add_custom_setting("map_loader_layers", 1024, TYPE_INT, PROPERTY_HINT_LAYERS_3D_PHYSICS)

	subcategory = "chunk_submodules"
	add_custom_setting("chunk_link_load_mode", Chunk3D.ChunkState.PARTIAL_BOTH, TYPE_INT, PROPERTY_HINT_ENUM, chunk_states)
	add_custom_setting("proximity_loader_shape", "SPHERE", TYPE_INT , PROPERTY_HINT_ENUM, "BOX,SPHERE")
	add_custom_setting("proximity_loader_radius", 50, TYPE_FLOAT)


func add_custom_setting(name: String, val: Variant, type: Variant.Type, hint:=-1, hint_str:=""):
	var path := "%s/%s/%s" % [CUSTOM_SETTING_ROOT_PATH, subcategory, name]
	
	if not ProjectSettings.has_setting(path): 
		ProjectSettings.set_setting(path, val)

	ProjectSettings.set_initial_value(path, val)

	if hint != -1:
		var prop_info := {
			"name": path,
			"type": type,
			"hint": hint,
		}
		if not hint_str.is_empty():
			prop_info["hint_string"] = hint_str
		ProjectSettings.add_property_info(prop_info)

	ProjectSettings.set_order(path, offset)
	offset += 1

	return path
