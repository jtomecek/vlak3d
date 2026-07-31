class_name GameOverlay
extends CanvasLayer


static func make(message: String, actions: Dictionary) -> GameOverlay:
	# actions: button label -> Callable
	var ov := GameOverlay.new()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.add_child(dim)
	# PRESET_CENTER only moves the anchors; the box's top-left would land on the
	# screen centre and the content would spill down-right. A full-rect
	# CenterContainer centres by construction, at any screen size.
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.add_child(center)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(box)
	var lbl := Label.new()
	lbl.text = message
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 48)
	box.add_child(lbl)
	for label: String in actions:
		var b := Button.new()
		b.text = label
		b.custom_minimum_size = Vector2(220, 56)
		b.pressed.connect(actions[label])
		box.add_child(b)
	return ov
