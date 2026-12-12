@tool
extends EditorPlugin

var inspector_plugin: EditorInspectorPlugin

func _enable_plugin():
	# Add autoloads here.
	pass


func _disable_plugin():
	# Remove autoloads here.
	pass


func _enter_tree():
	inspector_plugin = preload("res://addons/ViewportExporter/inspector_plugin.gd").new()
	add_inspector_plugin(inspector_plugin)

func _exit_tree():
	remove_inspector_plugin(inspector_plugin)
	pass
