extends TestCase


func _sim(ld: LevelData) -> TrainSim:
	var sim := TrainSim.new()
	sim.load_level(ld)
	return sim


func test_load_level_initial_state() -> void:
	var sim := _sim(TestLevels.bordered())
	assert_eq(sim.segments, [Vector2i(5, 5)] as Array[Vector2i])
	assert_eq(sim.heading, Vector2i.RIGHT)
	assert_eq(sim.phase, TrainSim.Phase.RUNNING)
	assert_eq(sim.gate_open, false)


func test_tick_moves_head_forward() -> void:
	var sim := _sim(TestLevels.bordered())
	sim.tick()
	assert_eq(sim.segments, [Vector2i(6, 5)] as Array[Vector2i])
	sim.tick()
	assert_eq(sim.segments, [Vector2i(7, 5)] as Array[Vector2i])


func test_wall_crashes() -> void:
	var ld := TestLevels.bordered()
	ld.walls[Vector2i(7, 5)] = true
	var sim := _sim(ld)
	sim.tick()
	assert_eq(sim.phase, TrainSim.Phase.RUNNING)
	sim.tick()
	assert_eq(sim.phase, TrainSim.Phase.CRASHED)
	assert_eq(sim.segments, [Vector2i(6, 5)] as Array[Vector2i], "no move into wall")


func test_out_of_bounds_is_wall() -> void:
	var ld := TestLevels.bordered()
	ld.walls.clear()  # open field; edge of grid must still crash
	ld.gate = Vector2i(18, 1)  # move the closed gate out of the train's path
	var sim := _sim(ld)
	for i in 14:
		sim.tick()
	assert_eq(sim.segments[0], Vector2i(19, 5))
	sim.tick()
	assert_eq(sim.phase, TrainSim.Phase.CRASHED)


func test_crashed_sim_stops_ticking() -> void:
	var ld := TestLevels.bordered()
	ld.walls[Vector2i(6, 5)] = true
	var sim := _sim(ld)
	sim.tick()
	assert_eq(sim.phase, TrainSim.Phase.CRASHED)
	var frozen := sim.segments.duplicate()
	sim.tick()
	assert_eq(sim.segments, frozen, "no movement after crash")
