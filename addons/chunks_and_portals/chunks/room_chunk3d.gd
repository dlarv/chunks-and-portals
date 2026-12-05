@tool
extends Chunk3D
class_name RoomChunk3D
## Loads the room the player is currently in.
##
## A room, floating in a void, usually connected to other rooms by Portals.

## Objects which can fully load chunk when entering it
<<<<<<< HEAD
@export_flags_3d_physics var transient_1_layers: int = ProjectSettings.get_setting("chunks_and_portals/global_chunk_settings/transient_1_layers")
## Objects which only load physics when entering chunk
@export_flags_3d_physics var transient_2_layers: int = ProjectSettings.get_setting("chunks_and_portals/global_chunk_settings/transient_2_layers")
## If chunk's visuals are partially unloaded, all VisualInstance3Ds will be changed to only render on these layers.
## Once chunk is fully loaded/unloaded, render layers will be reverted to original values.
@export_flags_3d_render var limited_visual_layers: int = ProjectSettings.get_setting("chunks_and_portals/global_chunk_settings/limited_visual_layers")
## If greater than 0, partially unloading visuals will only affect VisualInstance3Ds that are on these layers.
@export_flags_3d_render var limited_visual_mask: int = ProjectSettings.get_setting("chunks_and_portals/global_chunk_settings/limited_visual_mask")
=======
@export_flags_3d_physics var transient_1_layers: int = ProjectSettings.get_setting(SETTINGS_PATH + "transient_1_layers")
## Objects which only load physics when entering chunk
@export_flags_3d_physics var transient_2_layers: int = ProjectSettings.get_setting(SETTINGS_PATH + "transient_2_layers")
## If chunk's visuals are partially unloaded, all VisualInstance3Ds will be changed to only render on these layers.
## Once chunk is fully loaded/unloaded, render layers will be reverted to original values.
@export_flags_3d_render var limited_visual_layers: int = ProjectSettings.get_setting(SETTINGS_PATH + "limited_visual_layers")
## If greater than 0, partially unloading visuals will only affect VisualInstance3Ds that are on these layers.
@export_flags_3d_render var limited_visual_mask: int = ProjectSettings.get_setting(SETTINGS_PATH + "limited_visual_mask")
>>>>>>> db69e4c (Exported property default values are now set by ProjectSettings)

var _initial_visual_layers: Array[int]
var _visual_rids: Array[RID] = []


func setup() -> void:
	# Ensure mask watches for specials layers
	collision_mask |= transient_1_layers
	collision_mask |= transient_2_layers
	super.setup()


func _update_state(next_state:=ChunkState.LOAD_FULLY) -> void:
	var prev_visual_state := current_visual_state
	var prev_physics_state := current_physics_state
	super._update_state(next_state)

	# if visual LIMIT mode, only render on selected layers
	if current_visual_state == ChunkSubState.PARTIAL and prev_visual_state != ChunkSubState.PARTIAL:
		if len(_visual_rids) == 0:
			_retrieve_visual_instances(limited_visual_mask, _visual_rids, _initial_visual_layers, limited_visual_layers)
			return

		for rid in _visual_rids:
			RenderingServer.instance_set_layer_mask(rid, limited_visual_layers)

	elif prev_visual_state == ChunkSubState.PARTIAL and current_physics_state != ChunkSubState.PARTIAL:
		for i in len(_visual_rids):
			RenderingServer.instance_set_layer_mask(_visual_rids[i], _initial_visual_layers[i])


func _on_chunk_entered(body: Node3D) -> void:
	if body.collision_layer & transient_1_layers and not is_loaded:
		fully_load()
	elif body.collision_layer & transient_2_layers:
		add_object(body)

		if not is_loaded:
			partially_load()

	body_entered_chunk.emit(body, current_state)


func _on_chunk_exited(body: Node3D) -> void:
	if body.collision_layer & transient_1_layers:
		unload()
	elif body.collision_layer & transient_2_layers:
		remove_object(body)
	
	body_exited_chunk.emit(body, current_state)
