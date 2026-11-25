extends Node3D

const Bullet := preload("res://src/bullet.tscn")

@export var speed := 20.0
@export var lifetime := 10.0


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("shoot"):
		var bullet := Bullet.instantiate()
		add_child(bullet)
		bullet.apply_central_force(-get_parent().basis.z * speed)

		# var timer := Timer.new()
		# timer.one_shot = true
		# timer.wait_time = lifetime
		# bullet.add_child(timer)
		# timer.timeout.connect(func():
		# 	bullet.queue_free()
		# )
