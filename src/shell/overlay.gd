class_name GameOverlay
extends CanvasLayer


static func make(message: String, actions: Dictionary) -> GameOverlay:
	# actions: button label -> Callable
	var ov := GameOverlay.new()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.add_child(dim)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	ov.add_child(box)
	var lbl := Label.new()
	lbl.text = message
	lbl.add_theme_font_size_override("font_size", 48)
	box.add_child(lbl)
	for label: String in actions:
		var b := Button.new()
		b.text = label
		b.custom_minimum_size = Vector2(220, 56)
		b.pressed.connect(actions[label])
		box.add_child(b)
	return ov
