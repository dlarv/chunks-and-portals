@tool
extends Chunk3D
class_name RoomChunk3D
## Loads the room the player is currently in.
##
## A room, floating in a void, usually connected to other rooms by Portals.

## Objects which full load chunk upon entering.
@export_storage var transient_1_layers := -1
## Objects which only load physics when entering chunk
@export_storage var transient_2_layers := -1
## If chunk's visuals are partially unloaded, all VisualInstance3Ds will be changed to only render on these layers.
## Once chunk is fully loaded/unloaded, render layers will be reverted to original values.
@export_storage var limited_visual_layers := -1
## If greater than 0, partially unloading visuals will only affect VisualInstance3Ds that are on these layers.
@export_storage var limited_visual_mask := -1

var _initial_visual_layers: Array[int]
var _visual_rids: Array[RID] = []


func setup() -> void:
	print(ProjectSettings.get_setting(SETTINGS_PATH + "transient_1_layers"))

	if transient_1_layers == -1:
		transient_1_layers = ProjectSettings.get_setting(SETTINGS_PATH + "transient_1_layers", 256)
	if transient_2_layers == -1:
		transient_2_layers = ProjectSettings.get_setting(SETTINGS_PATH + "transient_2_layers", 512)
	if limited_visual_layers == -1:
		limited_visual_layers = ProjectSettings.get_setting(SETTINGS_PATH + "limited_visual_layers", 2)
	if limited_visual_mask == -1:
		limited_visual_mask = ProjectSettings.get_setting(SETTINGS_PATH + "limited_visual_mask", 1)

	# Ensure mask watches for specials layers
	collision_mask |= transient_1_layers
	collision_mask |= transient_2_layers
	super.setup()


func _update_state(next_state:=ChunkState.LOAD_FULLY) -> void:
	var prev_visual_state := current_visual_state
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
