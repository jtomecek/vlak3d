extends Node3D


func set_open(open: bool) -> void:
	get_node("bar").visible = not open
