extends Node3D

@onready var portal_camera2 = $Portal1/MeshInstance3D/SubViewport/CameraOrigin/Camera3D
@onready var portal_camera1 = $Portal2/MeshInstance3D/SubViewport/CameraOrigin/Camera3D
@onready var relative_player1 = $Portal2/MeshInstance3D/SubViewport/CameraOrigin/RelativePlayer
@onready var relative_player2 = $Portal1/MeshInstance3D/SubViewport/CameraOrigin/RelativePlayer

var player_inside_p1 = false
var player_inside_p2 = false
var player_node = null
var entered_dot_sign = null
var p1_z_sign
var p2_z_sign

func _ready():
	pass

func _process(delta):
	relative_player1.global_transform = get_viewport().get_camera_3d().global_transform
	portal_camera2.transform = relative_player1.transform
	relative_player2.global_transform = get_viewport().get_camera_3d().global_transform
	portal_camera1.transform = relative_player2.transform

	if (player_inside_p2):
		var new_p2_z_sign = sign(relative_player1.transform.origin.z)
		if p2_z_sign != new_p2_z_sign:
			#teleport player!
			var player_to_cur_portal_diff = player_node.global_transform.origin - $Portal2.global_transform.origin
			player_node.global_transform.origin = $Portal1.global_transform.origin + player_to_cur_portal_diff
			player_inside_p2 = false
			$Portal1/MeshInstance3D.visible = false
			
	if (player_inside_p1):
		var new_p1_z_sign = sign(relative_player2.transform.origin.z)
		if p1_z_sign != new_p1_z_sign:
			#teleport player!
			var player_to_cur_portal_diff = player_node.global_transform.origin - $Portal1.global_transform.origin
			player_node.global_transform.origin = $Portal2.global_transform.origin + player_to_cur_portal_diff
			player_inside_p1 = false
			$Portal2/MeshInstance3D.visible = false

func _on_AreaPortal2_body_entered(body):
	if body.name == "Player":
		player_node = body
		player_inside_p2 = true
		relative_player1.global_transform = get_viewport().get_camera_3d().global_transform
		p2_z_sign = sign(relative_player1.transform.origin.z)

func _on_AreaPortal2_body_exited(body):
	if body.name == "Player":
		player_inside_p2 = false
		$Portal2/MeshInstance3D.visible = true

func _on_AreaPortal1_body_entered(body):
	if body.name == "Player":
		player_node = body
		player_inside_p1 = true
		relative_player2.global_transform = get_viewport().get_camera_3d().global_transform
		p1_z_sign = sign(relative_player2.transform.origin.z)

func _on_AreaPortal1_body_exited(body):
	if body.name == "Player":
		player_inside_p1 = false
		$Portal1/MeshInstance3D.visible = true
