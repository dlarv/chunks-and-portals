extends Area3D
class_name PortalDisplacer

@export var link: PortalDisplacer
## If this is set, this portal will act as a one-way door, teleporting the object to this Marker3D.
@export var exit_override: Marker3D

var disabled := false

func _init():
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node3D) -> void:
	if not link or disabled: return
	link.disabled = true

	# Move object to other side while preserving relative offset
	var offset := body.global_position - global_position
	body.global_position = link.global_position + offset


func _on_body_exited(body: Node3D) -> void:
	link.disabled = false


