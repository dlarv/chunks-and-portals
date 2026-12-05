extends MeshInstance3D


func _ready() -> void:
	var timer := Timer.new()
	timer.wait_time = 0.01
	timer.one_shot = false
	add_child(timer)
	timer.start()

	timer.timeout.connect(double)


func double() -> void:
	var dupe := duplicate(true)
	get_parent().add_child(dupe)
	print("Doubled")
