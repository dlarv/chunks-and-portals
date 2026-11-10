@tool
extends Node3D
class_name Portal
## Container class for PortalDisplacer and PortalViewport. Provides tools and gizmos for easier editing.

@export var link: Portal
@export var size: Vector3

@export var use_viewport := true
@export var use_displacer := true

var viewport: PortalViewport
var displacer: PortalDisplacer
var was_initialized := false

var _searched_for_components := false


func _enter_tree() -> void:
	if Engine.is_editor_hint(): return
	if was_initialized or link == null: return

	if use_viewport or link.use_viewport:
		init_viewport()
		link.init_viewport()
	if use_displacer or link.use_displacer:
		init_displacer()
		link.init_displacer()

	was_initialized = true
	link.was_initialized = true


func init_viewport() -> void:
	viewport = get_portal_viewport()
	viewport.link = link.get_portal_viewport()
	viewport.size = size


func init_displacer() -> void:
	displacer = get_portal_displacer()
	displacer.link = link.get_portal_displacer()

	var shape := BoxShape3D.new()
	shape.size = size
	displacer.shape = shape


func get_portal_viewport() -> PortalViewport:
	if viewport != null:
		return viewport

	if not _searched_for_components:
		_find_components()
		if viewport != null:
			return viewport
	
	viewport = PortalViewport.new()
	add_child(viewport)

	return viewport


func get_portal_displacer() -> PortalDisplacer:
	if displacer != null:
		return displacer

	if not _searched_for_components:
		_find_components()
		if displacer != null:
			return displacer
	
	displacer = PortalDisplacer.new()
	add_child(displacer)

	return displacer


func _find_components() -> void:
	for child in get_children():
		if child is PortalViewport:
			viewport = child
			if Engine.is_editor_hint():
				print("Found PortalViewport")
		if child is PortalDisplacer:
			displacer = child
			if Engine.is_editor_hint():
				print("Found PortalDisplacer")

	_searched_for_components = true
