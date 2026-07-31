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
