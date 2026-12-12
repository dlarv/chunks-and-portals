extends Area3D
class_name PortalDisplacer

signal activated

@export var link: PortalDisplacer
## If this is set, this portal will act as a one-way door, teleporting the object to this Marker3D.
@export var exit_override: Marker3D
@export var shape: Shape3D:
	set(val):
		shape = val
		collider.shape = val
@export var offset: Vector3

var disabled := false
var collider: CollisionShape3D

func _init():
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)
	
	collider = CollisionShape3D.new()
	collider.shape = shape

	# Enabled by default, since if its in an unloaded chunk, logic will not work.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	if link == null and exit_override == null:
		monitoring = false
	add_child(collider)


func _on_body_entered(body: Node3D) -> void:
	if disabled: return
	if link: 
		link.disabled = true
	var other_side := get_exit_position()

	# Move object to other side while preserving relative offset
	var total_offset := body.global_position - global_position - offset
	body.global_position = other_side + total_offset
	activated.emit()


func _on_body_exited(_body: Node3D) -> void:
	if link:
		link.disabled = false


func get_exit_position() -> Vector3:
	if link:
		return link.global_position
	elif exit_override:
		return exit_override.global_position
	else:
		return Vector3.ZERO
