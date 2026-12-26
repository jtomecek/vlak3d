extends Control

## Level picker. Content is centred via a full-rect CenterContainer, because
## PRESET_CENTER alone only moves the anchors and leaves the content's
## top-left on the centre point.

const TITLE_FONT_SIZE := 40
const GRID_COLUMNS := 10
const CELL_SIZE := Vector2(72, 56)

# The Back button must clear Android's edge-gesture inset, or the system
# swallows the touch before the app ever sees it, and it must be at least a
# 48dp-ish target. The previous 45x31 button sitting 12px from the left edge
# failed on both counts and simply did not respond on a phone.
const BACK_SIZE := Vector2(150, 64)
const EDGE_MARGIN := Vector2(48, 40)


func _ready() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 24)
	center.add_child(column)

	var title := Label.new()
	title.text = "SELECT LEVEL"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", TITLE_FONT_SIZE)
	column.add_child(title)

	var grid := GridContainer.new()
	grid.columns = GRID_COLUMNS
	column.add_child(grid)
	for i in LevelsDb.count():
		var b := Button.new()
		b.text = str(i + 1)
		b.custom_minimum_size = CELL_SIZE
		b.disabled = not Save.is_unlocked(i)
		if Save.completed[i]:
			b.modulate = Color(0.6, 1.0, 0.6)
		var idx := i
		b.pressed.connect(func() -> void:
			Session.level_index = idx
			get_tree().change_scene_to_file("res://src/shell/level_screen.tscn"))
		grid.add_child(b)

	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = BACK_SIZE
	back.position = _safe_top_left()
	back.pressed.connect(_to_title)
	add_child(back)


## Top-left corner inset past any notch/gesture area the display reports.
func _safe_top_left() -> Vector2:
	var margin := EDGE_MARGIN
	var safe := DisplayServer.get_display_safe_area()
	var full := DisplayServer.screen_get_size()
	if full.x > 0 and full.y > 0 and safe.size.x > 0:
		# Convert the device-pixel inset into this viewport's coordinate space.
		var scale := Vector2(float(get_viewport_rect().size.x) / float(full.x),
				float(get_viewport_rect().size.y) / float(full.y))
		margin += Vector2(float(safe.position.x) * scale.x, float(safe.position.y) * scale.y)
	return margin


func _to_title() -> void:
	get_tree().change_scene_to_file("res://src/shell/title.tscn")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_to_title()
