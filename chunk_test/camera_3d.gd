extends Camera3D


@export var speed := 10.0


func _physics_process(delta: float) -> void:
	var dir := Input.get_vector("ui_left", "ui_right", "ui_up","ui_down")

	global_position.x += dir.x * speed
	global_position.z += dir.y * speed

	if Input.is_action_pressed("ui_select"):
		global_position.y += speed
	elif Input.is_key_pressed(KEY_SHIFT):
		global_position.y -= speed
		global_position.y = max(global_position.y, 5)
	elif Input.is_key_pressed(KEY_ESCAPE):
		global_position = Vector3(0, 15, 0)
