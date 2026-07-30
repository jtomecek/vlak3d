extends TestCase


func _level_with_items() -> LevelData:
	var ld := TestLevels.bordered()
	ld.items[Vector2i(7, 5)] = "A"
	ld.items[Vector2i(9, 5)] = "B"
	return ld


func test_collect_grows_wagon() -> void:
	var sim := TrainSim.new()
	sim.load_level(_level_with_items())
	sim.tick()
	sim.tick()  # onto item A at (7,5)
	assert_eq(sim.segments.size(), 2, "head + 1 wagon")
	assert_eq(sim.segments[0], Vector2i(7, 5))
	assert_eq(sim.segments[1], Vector2i(6, 5), "wagon on vacated cell")
	assert_eq(sim.segment_items, ["A"] as Array[String])
	assert_eq(sim.remaining_items(), 1)
	assert_eq(sim.gate_open, false)


func test_last_item_opens_gate() -> void:
	var sim := TrainSim.new()
	sim.load_level(_level_with_items())
	for i in 4:
		sim.tick()  # collects A then B
	assert_eq(sim.segment_items, ["A", "B"] as Array[String])
	assert_eq(sim.gate_open, true)


func test_closed_gate_crashes() -> void:
	var sim := TrainSim.new()
	var ld := TestLevels.bordered()
	ld.items[Vector2i(3, 3)] = "B"  # off the train's straight path: gate stays closed
	sim.load_level(ld)
	for i in 13:
		sim.tick()  # head reaches the closed gate cell (18,5) on tick 13
	assert_eq(sim.phase, TrainSim.Phase.CRASHED, "closed gate at (18,5) is a wall")
	assert_eq(sim.segments[0], Vector2i(17, 5), "no move onto closed gate")


func test_open_gate_completes() -> void:
	var sim := TrainSim.new()
	sim.load_level(_level_with_items())
	for i in 13:
		sim.tick()
	assert_eq(sim.phase, TrainSim.Phase.COMPLETE)
	assert_eq(sim.segments[0], Vector2i(18, 5), "head on gate cell")


func test_wagons_follow_through_turns() -> void:
	var sim := TrainSim.new()
	sim.load_level(_level_with_items())
	sim.tick()
	sim.tick()  # collect A, train len 2
	sim.queue_turn(TrainSim.TURN_RIGHT)
	sim.tick()
	assert_eq(sim.segments, [Vector2i(7, 6), Vector2i(7, 5)] as Array[Vector2i])


func test_self_collision_crashes() -> void:
	var sim := TrainSim.new()
	var ld := TestLevels.bordered()
	# 5 items in a row: train becomes 6 long, then U-turn back into itself.
	for x in range(6, 11):
		ld.items[Vector2i(x, 5)] = "C"
	ld.items[Vector2i(10, 4)] = "D"  # keep growing around the turn
	sim.load_level(ld)
	for i in 5:
		sim.tick()  # head at (10,5), length 6
	sim.queue_turn(TrainSim.TURN_LEFT)  # heading UP
	sim.queue_turn(TrainSim.TURN_LEFT)  # heading LEFT
	sim.tick()  # (10,4), collects D -> length 7
	sim.queue_turn(TrainSim.TURN_LEFT)  # heading DOWN
	sim.tick()  # (9,4)
	sim.tick()  # would enter (9,5) = own wagon -> crash
	assert_eq(sim.phase, TrainSim.Phase.CRASHED)


func test_moving_into_vacating_tail_is_safe() -> void:
	var sim := TrainSim.new()
	var ld := TestLevels.bordered()
	ld.items[Vector2i(6, 5)] = "E"
	ld.items[Vector2i(7, 5)] = "F"
	ld.items[Vector2i(7, 4)] = "G"
	sim.load_level(ld)
	sim.tick()  # collect E, len 2
	sim.tick()  # collect F, len 3: head (7,5), wagons (6,5),(5,5)
	sim.queue_turn(TrainSim.TURN_LEFT)  # UP
	sim.tick()  # collect G, len 4: head (7,4)
	sim.queue_turn(TrainSim.TURN_LEFT)  # LEFT
	sim.tick()  # head (6,4), segments: (6,4),(7,4),(7,5),(6,5) - tail is (6,5)
	sim.queue_turn(TrainSim.TURN_LEFT)  # DOWN
	sim.tick()  # head enters (6,5) = current tail cell, which vacates this tick
	assert_eq(sim.phase, TrainSim.Phase.RUNNING, "entering vacating tail cell is legal")
	assert_eq(sim.segments[0], Vector2i(6, 5))
