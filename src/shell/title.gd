extends Control


func _ready() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(box)
	var title := Label.new()
	title.text = "VLAK 3D"
	title.add_theme_font_size_override("font_size", 72)
	box.add_child(title)
	var sub := Label.new()
	sub.text = "A 3D remake of Miroslav Nemecek's VLAK (1993)"
	box.add_child(sub)
	if LevelsDb.load_error != "":
		var err := Label.new()
		err.text = "Level data error: " + LevelsDb.load_error
		err.modulate = Color.RED
		box.add_child(err)
		return
	var play := Button.new()
	play.text = "PLAY"
	play.custom_minimum_size = Vector2(220, 64)
	play.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://src/shell/level_select.tscn"))
	box.add_child(play)
