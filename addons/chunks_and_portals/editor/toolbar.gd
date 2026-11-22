@tool
extends Control

const PortalGizmo := preload("uid://cdub7paaq7tol")

var editor_selection
var portal_gizmo
var timer
var gizmos := []


# func _ready():
# 	editor_selection = EditorInterface.get_selection()
# 	editor_selection.selection_changed.connect(_on_selection_changed)
#
# 	timer = Timer.new()
# 	timer.wait_time = 0.3
# 	timer.autostart = true
# 	timer.one_shot = false
# 	add_child(timer)
# 	timer.timeout.connect(_on_timer_timeout)
#
#
# func _on_selection_changed() -> void:
# 	gizmos = []
#
# 	var nodes = editor_selection.get_top_selected_nodes()
# 	if len(nodes) == 0:
# 		hide()
# 		return
#
# 	hide()
# 	for node in nodes:
# 		if not node is Portal:
# 			continue
# 		show()
# 		gizmos.append_array(node.get_gizmos())
# 		if node.link:
# 			gizmos.append_array(node.link.get_gizmos())
#
#
# func _on_timer_timeout() -> void:
# 	for gizmo in gizmos:
# 		gizmo._redraw()
#
