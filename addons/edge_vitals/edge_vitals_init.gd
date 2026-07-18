# godot-plugin/addons/edge_vitals/edge_vitals_init.gd
@tool
extends EditorPlugin

func _enter_tree() -> void:
	# Binds the core script below into the system as an accessible, drop-in custom node object
	add_custom_type("EdgeVitals", "Node", preload("edge_vitals_node.gd"), null)

func _exit_tree() -> void:
	# Removes clean configurations from the engine memory when the plugin gets toggled off
	remove_custom_type("EdgeVitals")