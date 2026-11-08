@tool
extends Node3D
class_name Portal
## Container class for PortalDisplacer and PortalViewport. Provides tools and gizmos for easier editing.

@export var link: Portal:
	set(val):
		link = val
		_update_displacer()
		_update_viewport()

@export_tool_button("Add Viewport")
var add_vp := func():
	if viewport != null:
		remove_child(viewport)
	viewport = PortalViewport.new()
	add_child(viewport)
	viewport.name = "PortalViewport"
	viewport.owner = self

@export_tool_button("Add Displacer")
var add_disp := func():
	if displacer != null:
		remove_child(displacer)
	displacer = PortalDisplacer.new()
	add_child(displacer)
	displacer.name = "PortalDisplacer"
	displacer.owner = self


var viewport: PortalViewport
var displacer: PortalDisplacer


func _update_viewport() -> void:
	pass


func _update_displacer() -> void:
	pass
