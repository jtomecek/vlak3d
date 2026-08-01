extends TestCase


func test_map_colors_defined() -> void:
	for kind in ["wall", "gate_closed", "gate_open", "head", "wagon"]:
		assert_true(Minimap.map_color(kind).a > 0.0, "color for %s" % kind)


func test_minimap_size_covers_grid() -> void:
	var m := Minimap.new()
	m.setup(TrainSim.new())
	assert_eq(m.custom_minimum_size,
			Vector2(LevelData.WIDTH * Minimap.CELL_PX, LevelData.HEIGHT * Minimap.CELL_PX))
	m.free()


func test_tap_left_half_turns_left() -> void:
	assert_eq(Hud._turn_for_tap(0.0, 800.0), TrainSim.TURN_LEFT, "far left edge")
	assert_eq(Hud._turn_for_tap(399.9, 800.0), TrainSim.TURN_LEFT, "just left of center")


func test_tap_right_half_turns_right() -> void:
	assert_eq(Hud._turn_for_tap(400.0, 800.0), TrainSim.TURN_RIGHT, "exact center counts as right")
	assert_eq(Hud._turn_for_tap(799.9, 800.0), TrainSim.TURN_RIGHT, "far right edge")


func test_one_tap_is_accepted_exactly_once() -> void:
	# On a touch device Godot synthesises a mouse click from every touch, so a
	# single tap delivers an InputEventScreenTouch AND an InputEventMouseButton.
	# Accepting both queued two turns, which the 2-deep buffer ran on
	# consecutive ticks: a 180 spin into the train's own wagons.
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	var click := InputEventMouseButton.new()
	click.pressed = true
	click.button_index = MOUSE_BUTTON_LEFT

	var accepted := 0
	if Hud.accepts_tap(touch, true):
		accepted += 1
	if Hud.accepts_tap(click, true):
		accepted += 1
	assert_eq(accepted, 1, "one tap must turn once, not spin 180")


func test_desktop_mouse_and_touch_still_work() -> void:
	# With emulation off (desktop), a real click must still steer, and a genuine
	# touch on a desktop touchscreen must too.
	var click := InputEventMouseButton.new()
	click.pressed = true
	click.button_index = MOUSE_BUTTON_LEFT
	assert_true(Hud.accepts_tap(click, false), "real mouse click")
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	assert_true(Hud.accepts_tap(touch, false), "touchscreen tap")


func test_near_miss_on_pause_does_not_steer() -> void:
	# The pause button sits over the full-screen tap catcher, so a tap that
	# missed it by a few pixels used to fall through and be read as "turn
	# right" - a mis-tap did not just fail, it drove you into a wall.
	var pause := Rect2(Vector2(1100, 40), Hud.PAUSE_SIZE)
	assert_true(Hud.tap_is_dead(pause.get_center(), pause, Hud.PAUSE_DEAD_ZONE),
			"a tap on the button itself is dead to steering")
	var near_miss := pause.position + Vector2(-Hud.PAUSE_DEAD_ZONE * 0.5, -4.0)
	assert_true(Hud.tap_is_dead(near_miss, pause, Hud.PAUSE_DEAD_ZONE),
			"a near miss must not steer")
	var far_away := Vector2(600, 500)
	assert_true(not Hud.tap_is_dead(far_away, pause, Hud.PAUSE_DEAD_ZONE),
			"a genuine tap elsewhere still steers")


func test_tap_hints_only_shown_on_early_levels() -> void:
	assert_true(Hud.hints_enabled_for_level(1), "level 1 should show the hint")
	assert_true(Hud.hints_enabled_for_level(Hud.HINT_MAX_LEVEL), "last taught level should show the hint")
	assert_true(not Hud.hints_enabled_for_level(Hud.HINT_MAX_LEVEL + 1), "later levels should not nag")


func test_releases_and_other_buttons_do_not_turn() -> void:
	var release := InputEventScreenTouch.new()
	release.pressed = false
	assert_true(not Hud.accepts_tap(release, true), "touch release must not turn")
	var right_click := InputEventMouseButton.new()
	right_click.pressed = true
	right_click.button_index = MOUSE_BUTTON_RIGHT
	assert_true(not Hud.accepts_tap(right_click, false), "right click must not turn")
