extends TestCase

const EPS := 0.0001  # keeps float accumulation off the >= boundary


func _game(ld: LevelData = null) -> Game:
	var g := Game.new()
	g.start_level(ld if ld != null else TestLevels.bordered())
	return g


func test_no_tick_during_start_delay() -> void:
	var g := _game()
	g._process(Game.START_DELAY)
	assert_eq(g.sim.segments[0], Vector2i(5, 5), "train must not move yet")
	g.free()


func test_one_tick_advances_one_cell() -> void:
	var g := _game()
	g._process(Game.START_DELAY + TrainSim.TICK_SECONDS + EPS)
	assert_eq(g.sim.segments[0], Vector2i(6, 5))
	g.free()


func test_long_frame_catches_up_multiple_ticks() -> void:
	# A dropped frame must not silently swallow ticks - the sim would then run
	# slower than the original's 0.165s cadence whenever the device stutters.
	var g := _game()
	g._process(Game.START_DELAY + TrainSim.TICK_SECONDS * 3.0 + EPS)
	assert_eq(g.sim.segments[0], Vector2i(8, 5), "three ticks in one long frame")
	g.free()


func test_tick_alpha_stays_within_unit_range() -> void:
	var g := _game()
	g._process(Game.START_DELAY)
	for i in 20:
		g._process(TrainSim.TICK_SECONDS * 0.37)
		assert_true(g.tick_alpha >= 0.0 and g.tick_alpha <= 1.0,
				"tick_alpha out of range: %f" % g.tick_alpha)
	g.free()


func test_tick_alpha_tracks_fractional_progress_through_a_tick() -> void:
	# The clampf() in _process guarantees the 0..1 range structurally, but says
	# nothing about whether the accumulator maths inside actually produces the
	# fraction of a tick elapsed. Pin that meaning directly.
	var g := _game()
	g._process(Game.START_DELAY + TrainSim.TICK_SECONDS + EPS)
	assert_true(g.tick_alpha < 0.05, "just after a tick boundary alpha should be near 0, got %f" % g.tick_alpha)

	var prev := g.tick_alpha
	g._process(TrainSim.TICK_SECONDS * 0.5)
	assert_true(absf(g.tick_alpha - 0.5) < 0.05,
			"advancing half a tick should read ~0.5, got %f" % g.tick_alpha)
	assert_true(g.tick_alpha > prev, "alpha must progress monotonically within a tick")

	prev = g.tick_alpha
	g._process(TrainSim.TICK_SECONDS * 0.3)
	assert_true(absf(g.tick_alpha - 0.8) < 0.05,
			"advancing 0.3 more of a tick should read ~0.8, got %f" % g.tick_alpha)
	assert_true(g.tick_alpha > prev, "alpha must keep progressing monotonically within a tick")

	# Advancing past the tick boundary (0.8 + 0.5 = 1.3 ticks) fires the next
	# tick and the accumulator's remainder (~0.3 of a tick) is what is left,
	# so alpha must drop back down rather than keep climbing toward 1.
	prev = g.tick_alpha
	g._process(TrainSim.TICK_SECONDS * 0.5)
	assert_true(absf(g.tick_alpha - 0.3) < 0.05,
			"alpha should drop back to ~0.3 after the next tick fires, got %f" % g.tick_alpha)
	assert_true(g.tick_alpha < prev, "alpha should drop back after the next tick fires")
	g.free()


func test_prev_segments_is_a_snapshot_not_an_alias() -> void:
	# If prev_segments aliased the live array, both reads would show the same
	# cell and the camera would interpolate from a position to itself.
	var g := _game()
	g._process(Game.START_DELAY + TrainSim.TICK_SECONDS + EPS)
	assert_eq(g.prev_segments[0], Vector2i(5, 5), "prev holds the pre-tick cell")
	assert_eq(g.sim.segments[0], Vector2i(6, 5), "sim holds the post-tick cell")
	g._process(TrainSim.TICK_SECONDS)
	assert_eq(g.prev_segments[0], Vector2i(6, 5))
	assert_eq(g.sim.segments[0], Vector2i(7, 5))
	g.free()


func test_finished_fires_exactly_once_on_crash() -> void:
	var ld := TestLevels.bordered()
	ld.walls[Vector2i(6, 5)] = true
	var g := _game(ld)
	var calls := [0]
	g.finished.connect(func(_won: bool) -> void: calls[0] += 1)
	g._process(Game.START_DELAY + TrainSim.TICK_SECONDS * 5.0)
	assert_eq(g.sim.phase, TrainSim.Phase.CRASHED)
	assert_eq(calls[0], 1, "finished emitted once, not once per later frame")
	g.free()
