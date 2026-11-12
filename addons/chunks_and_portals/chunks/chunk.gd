extends Area3D

signal loaded
signal unloaded


@export var disable_on_unload := true
@export var hide_on_unload := true
@export var blacklist: Array[Node]
@export var volatiles: Array[Node3D]

## In editor, this should only really be used to whitelist CollisionShape3Ds that should be unloaded
@export var whitelist: Array[Node]

var _volatiles: Dictionary[Node3D, Transform3D] = {}
var _thread: Thread


func _ready() -> void:
	_thread = Thread.new()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	var children := get_children()

	for child in whitelist:
		var idx := child.get_index()
		if children[idx] == child:
			children[idx] = null
		# Remove non-children objects from whitelist
		# These should be part of graylist (not yet implemented)
		elif child.get_parent() != self:
			whitelist.remove_at(whitelist.find(child))


	for child in blacklist:
		var idx := child.get_index()
		if children[idx] == child:
			children[idx] = null

	# Append remaining children to whitelist
	for child in children:
		if child == null or child is CollisionShape3D:
			continue
		whitelist.append(child)
	
	_volatiles = {}
	for volatile in volatiles:
		_volatiles[volatile] = volatile.global_transform
	
	# Force unload chunk
	_on_body_exited(null)


func load() -> void:
	for child in whitelist:
		if disable_on_unload:
			child.set_deferred("process_mode", Node.PROCESS_MODE_INHERIT)
		if hide_on_unload:
			child.call_deferred("show")

	call_deferred("emit_signal", "loaded")


func unload() -> void:
	for node in _volatiles:
		node.set_deferred("global_transform", _volatiles[node])

	for child in whitelist:
		if disable_on_unload:
			child.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)
		if hide_on_unload:
			child.call_deferred("hide")
	
	call_deferred("emit_signal", "unloaded")


func _on_body_entered(body: Node3D) -> void:
	if _thread.is_started():
		_thread.wait_to_finish()
	_thread.start(self.load)


func _on_body_exited(body: Node3D) -> void:
	if _thread.is_started():
		_thread.wait_to_finish()
	_thread.start(self.unload)
