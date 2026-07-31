extends TestCase


func _fwd(h: Vector2i) -> Vector3:
	return Vector3(0, 0, -1).rotated(Vector3.UP, TrainView.yaw_for(h))


func test_yaw_maps_headings_to_world_forward() -> void:
	assert_true(_fwd(Vector2i.RIGHT).distance_to(Vector3(1, 0, 0)) < 0.001, "RIGHT")
	assert_true(_fwd(Vector2i.LEFT).distance_to(Vector3(-1, 0, 0)) < 0.001, "LEFT")
	assert_true(_fwd(Vector2i.DOWN).distance_to(Vector3(0, 0, 1)) < 0.001, "DOWN")
	assert_true(_fwd(Vector2i.UP).distance_to(Vector3(0, 0, -1)) < 0.001, "UP")


func test_wagon_sync_survives_level_completion() -> void:
	# The completing tick leaves segments.size() - 1 one greater than
	# segment_items.size(), because the gate cell is pushed as a head with no
	# cargo. Rendering a frame in that state must not index past segment_items.
	# Any runtime error here fails the run via run_tests.sh's SCRIPT ERROR net.
	var ld := TestLevels.bordered()
	ld.items[Vector2i(6, 5)] = "A"
	ld.items[Vector2i(7, 5)] = "B"
	var g := Game.new()
	g.start_level(ld)
	# Game._process now caps catch-up at 3 ticks per frame, so 13 ticks must be
	# driven across several frames rather than one giant delta.
	g._process(Game.START_DELAY)
	for i in 5:
		g._process(TrainSim.TICK_SECONDS * 3.0 + 0.0001)
	assert_eq(g.sim.phase, TrainSim.Phase.COMPLETE, "level should have completed")
	assert_true(g.sim.segments.size() - 1 > g.sim.segment_items.size(),
			"completion is expected to leave more segments than cargo records")
	g._train_view._process(0.016)
	assert_eq(g._train_view._wagons.size(), g.sim.segment_items.size(),
			"one wagon node per cargo record, never more")
	g.free()
