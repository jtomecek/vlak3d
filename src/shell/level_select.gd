extends Control


func _ready() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var grid := GridContainer.new()
	grid.columns = 10
	center.add_child(grid)
	for i in LevelsDb.count():
		var b := Button.new()
		b.text = str(i + 1)
		b.custom_minimum_size = Vector2(72, 56)
		b.disabled = not Save.is_unlocked(i)
		if Save.completed[i]:
			b.modulate = Color(0.6, 1.0, 0.6)
		var idx := i
		b.pressed.connect(func() -> void:
			Session.level_index = idx
			get_tree().change_scene_to_file("res://src/game/game.tscn"))
		grid.add_child(b)
	var back := Button.new()
	back.text = "Back"
	back.position = Vector2(12, 12)
	back.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://src/shell/title.tscn"))
	add_child(back)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().change_scene_to_file("res://src/shell/title.tscn")
