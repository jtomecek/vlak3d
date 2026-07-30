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


func test_rotated_maps_every_heading() -> void:
	# The steering convention has no downstream guard: Task 7's replay derives
	# each turn from consecutive headings using rotated() itself, so an inverted
	# left/right would still pass all 50 levels while the game steers backwards.
	# Pin the whole map here — testing one heading per direction is not enough,
	# because a heading with a zero component leaves one coefficient's sign
	# unverified.
	assert_eq(TrainSim.rotated(Vector2i.RIGHT, TrainSim.TURN_RIGHT), Vector2i.DOWN)
	assert_eq(TrainSim.rotated(Vector2i.DOWN, TrainSim.TURN_RIGHT), Vector2i.LEFT)
	assert_eq(TrainSim.rotated(Vector2i.LEFT, TrainSim.TURN_RIGHT), Vector2i.UP)
	assert_eq(TrainSim.rotated(Vector2i.UP, TrainSim.TURN_RIGHT), Vector2i.RIGHT)
	assert_eq(TrainSim.rotated(Vector2i.RIGHT, TrainSim.TURN_LEFT), Vector2i.UP)
	assert_eq(TrainSim.rotated(Vector2i.UP, TrainSim.TURN_LEFT), Vector2i.LEFT)
	assert_eq(TrainSim.rotated(Vector2i.LEFT, TrainSim.TURN_LEFT), Vector2i.DOWN)
	assert_eq(TrainSim.rotated(Vector2i.DOWN, TrainSim.TURN_LEFT), Vector2i.RIGHT)


func test_double_tap_left_buffers_u_turn() -> void:
	# Behavioural counterpart to the right-turn double tap: the second left turn
	# starts from UP, whose y component is non-zero, so it actually exercises the
	# coefficient that test_turn_left_from_right_goes_up cannot.
	var sim := _sim()
	sim.queue_turn(TrainSim.TURN_LEFT)
	sim.queue_turn(TrainSim.TURN_LEFT)
	sim.tick()
	assert_eq(sim.heading, Vector2i.UP)
	sim.tick()
	assert_eq(sim.heading, Vector2i.LEFT)
	assert_eq(sim.segments[0], Vector2i(4, 4))
