@tool
extends Node3D

signal test_finished

const BUFFER_AMOUNT := 1.0

@export var size := Vector2i(100, 100)
@export var objs_per_chunk := 10
@export var chunk_size := Vector3(10, 10, 10)
@export var blacklist_percentage := 0.1

@export_tool_button("Generate")
var generate_button := generate

var plane_size: Vector2:
	get: return Vector2(chunk_size.x, chunk_size.z)
var bounds: Vector3:
	get: return Vector3(chunk_size.x / 2, chunk_size.y / 2, chunk_size.z / 2)

var even_material: StandardMaterial3D
var odd_material: StandardMaterial3D
var _counter := 0
var _start_time: float


func _ready() -> void:
	even_material = StandardMaterial3D.new()
	even_material.albedo_color = Color.WHITE

	odd_material = StandardMaterial3D.new()
	odd_material.albedo_color = Color.BLACK

	if not Engine.is_editor_hint():
		run_tests()


func run_tests() -> void:
	# print("Starting multithreaded test")
	# _counter = 0
	# _start_time = Time.get_ticks_usec()
	# $ChunkManager3D.setup_multithreaded()
	# await test_finished

	print("Starting non-deferred test")
	_start_time = Time.get_ticks_usec()
	$ChunkManager3D.setup_non_deferred()
	await test_finished


	# print("Starting deferred test")
	# _counter = 0
	# generate()
	# _start_time = Time.get_ticks_usec()
	# $ChunkManager3D.setup_chunks()


func generate() -> void:
	for child in %Chunks.get_children(): 
		%Chunks.remove_child(child)

	for x in size.x:
		for y in size.y:
			var pos := Vector3(
				x * (chunk_size.x + BUFFER_AMOUNT * 2),
				0,
				y * (chunk_size.z + BUFFER_AMOUNT * 2),
			)
			create_chunk(pos, (x + y) % 2 == 0)


func create_chunk(pos: Vector3, is_even: bool) -> void:
	var chunk := Chunk3D.new()
	%Chunks.add_child(chunk)
	chunk.global_position = pos
	chunk.owner = get_tree().edited_scene_root
	if not chunk.setup_finished.is_connected(_on_chunk_setup_finished):
		chunk.connect("setup_finished", _on_chunk_setup_finished, CONNECT_PERSIST)


	var collider := CollisionShape3D.new()
	collider.shape = BoxShape3D.new()
	collider.shape.size = chunk_size
	chunk.add_child(collider)
	collider.owner = get_tree().edited_scene_root

	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = plane_size
	ground.material_override = even_material if is_even else odd_material
	ground.position.y = -chunk_size.y / 2
	chunk.add_child(ground)
	ground.owner = get_tree().edited_scene_root

	for i in objs_per_chunk:
		var ball := create_obj()
		chunk.add_child(ball)
		ball.owner = get_tree().edited_scene_root

		if randf() <= blacklist_percentage:
			chunk.ignored_objects.append(ball)


func create_obj() -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	obj.mesh = SphereMesh.new()

	var radius := randf_range(.5, 3)
	obj.mesh.radius = radius
	obj.mesh.height = radius * 2

	obj.position = Vector3(
		randf_range(-bounds.x, bounds.x),
		randf_range(-bounds.y, bounds.y),
		randf_range(-bounds.z, bounds.z)
	)

	return obj


func _on_chunk_setup_finished() -> void:
	_counter += 1

	if _counter >= size.x * size.y:
		print(Time.get_ticks_usec() - _start_time)
		await get_tree().create_timer(0.5).timeout
		test_finished.emit()
