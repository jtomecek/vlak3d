extends TestCase


func _turn_for(from: Vector2i, to: Vector2i) -> int:
	# 0 = straight, TURN_LEFT/TURN_RIGHT, 99 = reverse (illegal)
	if from == to:
		return 0
	if TrainSim.rotated(from, TrainSim.TURN_RIGHT) == to:
		return TrainSim.TURN_RIGHT
	if TrainSim.rotated(from, TrainSim.TURN_LEFT) == to:
		return TrainSim.TURN_LEFT
	return 99


const MOVE_DIRS := {
	"U": Vector2i.UP, "D": Vector2i.DOWN, "L": Vector2i.LEFT, "R": Vector2i.RIGHT,
}


func test_official_solutions_complete_every_level() -> void:
	var f := FileAccess.open("res://data/levels.json", FileAccess.READ)
	assert_true(f != null, "data/levels.json missing")
	if f == null:
		return
	var doc: Dictionary = JSON.parse_string(f.get_as_text())
	var levels: Array = doc["levels"]
	for i in levels.size():
		var ld := LevelData.from_dict(levels[i])
		var sim := TrainSim.new()
		sim.load_level(ld)
		var expected := Vector2i(ld.heading)
		for k in ld.solution.length():
			var want: Vector2i = MOVE_DIRS[ld.solution[k]]
			var turn := _turn_for(expected, want)
			assert_true(turn != 99, "level %d: reverse move at step %d" % [i + 1, k])
			if turn != 0:
				sim.queue_turn(turn)
			expected = want
			sim.tick()
			if sim.phase == TrainSim.Phase.CRASHED:
				break
		assert_eq(sim.phase, TrainSim.Phase.COMPLETE,
				"level %d (password %s) not completed by official solution" % [i + 1, ld.password])
