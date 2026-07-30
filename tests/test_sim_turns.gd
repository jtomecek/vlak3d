extends TestCase


func _sim() -> TrainSim:
	var sim := TrainSim.new()
	sim.load_level(TestLevels.bordered())
	return sim


func test_turn_right_from_right_goes_down() -> void:
	var sim := _sim()
	sim.queue_turn(TrainSim.TURN_RIGHT)
	sim.tick()
	assert_eq(sim.heading, Vector2i.DOWN)
	assert_eq(sim.segments[0], Vector2i(5, 6))


func test_turn_left_from_right_goes_up() -> void:
	var sim := _sim()
	sim.queue_turn(TrainSim.TURN_LEFT)
	sim.tick()
	assert_eq(sim.heading, Vector2i.UP)
	assert_eq(sim.segments[0], Vector2i(5, 4))


func test_double_tap_buffers_u_turn() -> void:
	var sim := _sim()
	sim.queue_turn(TrainSim.TURN_RIGHT)
	sim.queue_turn(TrainSim.TURN_RIGHT)
	sim.tick()
	assert_eq(sim.heading, Vector2i.DOWN)
	sim.tick()
	assert_eq(sim.heading, Vector2i.LEFT)
	assert_eq(sim.segments[0], Vector2i(4, 6))


func test_queue_caps_at_two() -> void:
	var sim := _sim()
	sim.queue_turn(TrainSim.TURN_RIGHT)
	sim.queue_turn(TrainSim.TURN_RIGHT)
	sim.queue_turn(TrainSim.TURN_RIGHT)  # dropped
	sim.tick()
	sim.tick()
	sim.tick()
	assert_eq(sim.heading, Vector2i.LEFT, "third turn must be dropped")


func test_no_queue_after_crash() -> void:
	var sim := _sim()
	sim.phase = TrainSim.Phase.CRASHED
	sim.queue_turn(TrainSim.TURN_LEFT)
	sim.phase = TrainSim.Phase.RUNNING
	sim.tick()
	assert_eq(sim.heading, Vector2i.RIGHT, "turns queued while crashed are ignored")
