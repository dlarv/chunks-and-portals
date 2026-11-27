extends Node
class_name PortalChunkLink
## Combines ChunkLink and TargetedLoader, optimized to work specifically with Portals.


var chunk_a: Chunk3D
var chunk_b: Chunk3D
var viewport: PortalViewport
var process_parent: Node

var _timer: Timer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	var parent := get_parent()
	assert(parent is Portal or parent is PortalViewport)

	# Direct child of Portal
	if parent is Portal:
		process_parent = parent
		viewport = parent.viewport
	# Child of PortalViewport with Portal grandparent.
	elif parent.get_parent() is Portal:
		process_parent = parent.get_parent()
		viewport = parent
	# Standalone PortalViewport
	else:
		process_parent = parent
		viewport = parent

	var portal_b = parent.link

	chunk_a = _find_chunk_ancestor(viewport)
	chunk_b = _find_chunk_ancestor(portal_b)
	if chunk_a == null or chunk_b == null: 
		push_warning("Either PortalA or PortalB are not inside a Chunk. PortalChunkLink(%s) is missing one or both Chunk3D parents." % name) 
		return

	_timer = Timer.new()
	_timer.wait_time = ChunkLink.UPDATE_DELAY
	_timer.one_shot = true
	_timer.autostart = false
	_timer.timeout.connect(_update_state)
	add_child(_timer)

	chunk_a.loaded.connect(_timer.start)
	chunk_a.unloaded.connect(_timer.start)
	chunk_b.loaded.connect(_timer.start)
	chunk_b.unloaded.connect(_timer.start)

	chunk_a.ignore_object(process_parent)
	_update_state()


func _get_configuration_warnings() -> PackedStringArray:
	if not get_parent() is PortalViewport and not get_parent() is Portal:
		return ["PortalChunkLink expects to be child of PortalViewport or Portal and may not work correctly otherwise."]
	return []


func _update_state() -> void:
	if chunk_a.is_loaded:
		viewport.mesh_instance.show()
		process_parent.process_mode = Node.PROCESS_MODE_INHERIT
		viewport.set_ignore_notifier(false)
	elif chunk_b.is_loaded:
		viewport.mesh_instance.hide()
		viewport.set_ignore_notifier(true)
		process_parent.process_mode = Node.PROCESS_MODE_INHERIT
	else:
		process_parent.process_mode = Node.PROCESS_MODE_DISABLED
		viewport.mesh_instance.hide()
		viewport.set_ignore_notifier(false)
		

func _find_chunk_ancestor(root: Node) -> Chunk3D:
	if root == null:
		return null
		
	var parent := root.get_parent()

	while parent != null and not parent is Chunk3D:
		parent = parent.get_parent()
	
	return parent
