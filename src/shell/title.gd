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

	var speed_label := Label.new()
	speed_label.text = "Speed"
	speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(speed_label)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	# A ButtonGroup makes the buttons behave as radio buttons - selecting one
	# un-presses the others - and Godot's default theme renders the pressed
	# state visibly differently, satisfying "current selection visually
	# distinct" without any bespoke styling.
	var group := ButtonGroup.new()
	for i in Difficulty.TIERS.size():
		var b := Button.new()
		b.text = Difficulty.TIERS[i]["name"]
		b.custom_minimum_size = Vector2(150, 48)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == Save.difficulty_index
		var idx := i
		b.pressed.connect(func() -> void: Save.set_difficulty(idx))
		row.add_child(b)
