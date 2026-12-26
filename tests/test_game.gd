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


func test_tick_interval_follows_selected_difficulty() -> void:
	# Game must take its cadence from the selected speed tier rather than
	# hardcoding TrainSim.TICK_SECONDS. Set tick_seconds directly (the field
	# _ready() would otherwise populate from Save/Difficulty, but start_level()
	# here is driven headlessly, same as every other test in this file) and
	# check ticks actually land on that interval rather than the default one.
	var g := Game.new()
	g.tick_seconds = Difficulty.seconds_per_cell(0)  # Relaxed: 0.28s/cell
	g.start_level(TestLevels.bordered())
	g._process(Game.START_DELAY)
	assert_eq(g.sim.segments[0], Vector2i(5, 5), "no tick yet during start delay")
	# One default-speed tick (TICK_SECONDS = 0.165s) must NOT be enough time
	# at the slower Relaxed cadence.
	g._process(TrainSim.TICK_SECONDS + EPS)
	assert_eq(g.sim.segments[0], Vector2i(5, 5), "0.165s must not be enough at 0.28s/cell")
	# The remainder to reach a full Relaxed cell.
	g._process(g.tick_seconds - TrainSim.TICK_SECONDS + EPS)
	assert_eq(g.sim.segments[0], Vector2i(6, 5), "one full 0.28s cell elapsed")
	g.free()


func test_tick_seconds_defaults_to_train_sim_tick_seconds() -> void:
	# Callers that never call _ready() (every headless test in this suite,
	# including the 50-level fidelity replay) must keep getting the original
	# 1993 cadence unless they explicitly opt into something else.
	var g := Game.new()
	assert_eq(g.tick_seconds, TrainSim.TICK_SECONDS)
	g.free()


func test_long_frame_catches_up_multiple_ticks() -> void:
	# A dropped frame must not silently swallow ticks - the sim would then run
	# slower than the original's 0.165s cadence whenever the device stutters.
	var g := _game()
	g._process(Game.START_DELAY + TrainSim.TICK_SECONDS * 3.0 + EPS)
	assert_eq(g.sim.segments[0], Vector2i(8, 5), "three ticks in one long frame")
	g.free()


func test_very_long_frame_clamps_to_three_ticks() -> void:
	# A resume-from-background, OS hitch, or GC pause must not run a pile of
	# blind ticks with no player input - clamp the catch-up backlog.
	var g := _game()
	g._process(Game.START_DELAY + TrainSim.TICK_SECONDS * 20.0 + EPS)
	assert_eq(g.sim.segments[0], Vector2i(8, 5), "at most three ticks caught up in one frame")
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


func test_tick_alpha_settles_to_one_on_win() -> void:
	# The completing tick must not leave the train frozen partway into the
	# gate cell at whatever fraction the accumulator happened to hold.
	var ld := TestLevels.bordered()
	ld.items[Vector2i(6, 5)] = "A"
	var g := Game.new()
	g.start_level(ld)
	g._process(Game.START_DELAY)
	for i in 4:
		g._process(TrainSim.TICK_SECONDS * 3.0 + 0.0001)
	# This final partial-tick frame completes the level while leaving a
	# fractional remainder (~0.5 of a tick) in the accumulator.
	g._process(TrainSim.TICK_SECONDS * 1.5)
	assert_eq(g.sim.phase, TrainSim.Phase.COMPLETE, "level should have completed")
	assert_eq(g.tick_alpha, 1.0, "tick_alpha must settle at 1.0 when the level completes")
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


func test_countdown_shows_three_at_level_start() -> void:
	var g := _game()
	assert_eq(g.countdown_number(), 3, "countdown must start at 3")
	g.free()


func test_countdown_progresses_three_two_one() -> void:
	var g := _game()
	assert_eq(g.countdown_number(), 3)
	g._process(Game.COUNTDOWN_STEP_SECONDS)
	assert_eq(g.countdown_number(), 2, "drops to 2 after one step")
	g._process(Game.COUNTDOWN_STEP_SECONDS)
	assert_eq(g.countdown_number(), 1, "drops to 1 after two steps")
	g.free()


func test_countdown_reaches_zero_exactly_when_start_delay_elapses() -> void:
	# Pinned against the constant (not a hardcoded 1.8) so retuning
	# COUNTDOWN_STEP_SECONDS cannot silently break this relationship.
	var g := _game()
	g._process(Game.START_DELAY - EPS)
	assert_true(g.countdown_number() > 0, "countdown still running just before START_DELAY")
	g._process(EPS * 2.0)
	assert_eq(g.countdown_number(), 0, "countdown finished once START_DELAY has elapsed")
	g.free()


func test_no_tick_fires_while_countdown_is_running() -> void:
	var g := _game()
	for i in Game.COUNTDOWN_STEPS:
		g._process(Game.COUNTDOWN_STEP_SECONDS - EPS)
		assert_true(g.countdown_number() > 0, "countdown still showing a digit")
		assert_eq(g.sim.segments[0], Vector2i(5, 5), "train must not move during the countdown")
		g._process(EPS)
	assert_eq(g.countdown_number(), 0, "countdown has finished")
	assert_eq(g.sim.segments[0], Vector2i(5, 5), "still no tick right as the countdown finishes")


func test_first_tick_fires_immediately_after_countdown_completes() -> void:
	# "Immediately" pinned against the real constants: the first tick lands at
	# START_DELAY + tick_seconds, not at some hardcoded wall-clock time.
	var g := _game()
	g._process(Game.START_DELAY + EPS)
	assert_eq(g.countdown_number(), 0, "countdown must have completed")
	assert_eq(g.sim.segments[0], Vector2i(5, 5), "tick_seconds have not elapsed yet")
	g._process(TrainSim.TICK_SECONDS)
	assert_eq(g.sim.segments[0], Vector2i(6, 5), "first tick fires right after the countdown")
	g.free()


func test_countdown_resets_on_level_restart() -> void:
	var g := _game()
	g._process(Game.START_DELAY + TrainSim.TICK_SECONDS + EPS)
	assert_eq(g.countdown_number(), 0, "countdown finished before the restart")
	g.start_level(TestLevels.bordered())
	assert_eq(g.countdown_number(), 3, "restarting a level (e.g. after a crash) shows the countdown again")
	assert_eq(g.sim.segments[0], Vector2i(5, 5), "train back at its start position")
	g.free()


func test_countdown_length_is_independent_of_difficulty() -> void:
	# Orientation time, not pacing: the countdown must take the same
	# wall-clock time to finish at every speed tier, even though the tiers'
	# own tick cadence (and so the first actual tick) differ.
	var relaxed := Game.new()
	relaxed.tick_seconds = Difficulty.seconds_per_cell(0)  # Relaxed: 0.28s/cell
	relaxed.start_level(TestLevels.bordered())
	var original := Game.new()
	original.tick_seconds = Difficulty.seconds_per_cell(2)  # Original: 0.165s/cell
	original.start_level(TestLevels.bordered())

	relaxed._process(Game.START_DELAY - EPS)
	original._process(Game.START_DELAY - EPS)
	assert_true(relaxed.countdown_number() > 0, "relaxed: countdown not finished just before START_DELAY")
	assert_true(original.countdown_number() > 0, "original: countdown not finished just before START_DELAY")

	relaxed._process(EPS * 2.0)
	original._process(EPS * 2.0)
	assert_eq(relaxed.countdown_number(), 0, "relaxed: countdown finishes exactly at START_DELAY")
	assert_eq(original.countdown_number(), 0, "original: countdown finishes at the same wall-clock moment")
	# Neither has actually ticked yet at this instant - that's still governed
	# by each tier's own tick_seconds, which the countdown must not affect.
	assert_eq(relaxed.sim.segments[0], Vector2i(5, 5))
	assert_eq(original.sim.segments[0], Vector2i(5, 5))
	relaxed.free()
	original.free()
