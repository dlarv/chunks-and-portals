extends Node3D

@export var speed = 1.0


# Called when the node enters the scene tree for the first time.
func _ready():
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	rotate_x(delta*speed)
	rotate_y(delta*speed)
	rotate_z(delta*speed)
	pass
