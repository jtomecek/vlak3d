extends TestCase

const EPS := 0.0001
const SAVE_PATH := "user://test_level_screen_save.json"


# Runs the real screen without a scene tree. Only what needs a live tree is
# replaced: the autoload lookups, the tree's pause flag and the delayed overlay.
# Save, LevelsDb and Session are the real scripts, the save on a test path.
class DetachedScreen extends LevelScreen:
	var save: Node = load("res://src/shell/save_data.gd").new()
	var db: Node = load("res://src/shell/levels_db.gd").new()
	var session: Node = load("res://src/shell/session.gd").new()
	var paused := false
	var results: Array[bool] = []

	func _save() -> Node:
		return save

	func _levels_db() -> Node:
		return db

	func _session() -> Node:
		return session

	func _set_paused(value: bool) -> void:
		paused = value

	func _show_result_after_pause(won: bool) -> void:
		results.append(won)


func _dispose(s: DetachedScreen) -> void:
	s.save.free()
	s.db.free()
	s.session.free()
	s.free()


func _screen(ld: LevelData, difficulty := Difficulty.DEFAULT_INDEX) -> DetachedScreen:
	DirAccess.remove_absolute(SAVE_PATH)
	var s := DetachedScreen.new()
	s.save.setup(3, SAVE_PATH)
	s.save.difficulty_index = difficulty
	var levels: Array[LevelData] = [ld, ld, ld]
	s.db.levels = levels
	s.session.level_index = 1
	s._start()
	return s


func _winnable() -> LevelData:
	var ld := TestLevels.bordered()
	ld.items[Vector2i(6, 5)] = "A"
	return ld


func _crashing() -> LevelData:
	var ld := TestLevels.bordered()
	ld.walls[Vector2i(6, 5)] = true
	return ld


func _run_to_end(s: DetachedScreen) -> void:
	s._game._process(Game.START_DELAY)
	for i in 10:
		s._game._process(s._game.tick_seconds * 3.0 + EPS)


func _overlays(s: DetachedScreen) -> int:
	return s.get_children().filter(func(c: Node) -> bool: return c is GameOverlay and c.visible).size()


func test_game_gets_the_chosen_level_and_speed() -> void:
	var s := _screen(_winnable(), 0)
	assert_eq(s._game.level_number, 2, "level_index 1 is level 2")
	assert_eq(s._game.tick_seconds, Difficulty.seconds_per_cell(0))
	_dispose(s)


func test_win_is_on_disk_on_the_winning_tick() -> void:
	# The finish overlay waits; the save must not, or closing the app in that
	# gap loses the win.
	var s := _screen(_winnable())
	_run_to_end(s)
	assert_eq(s._game.sim.phase, TrainSim.Phase.COMPLETE, "sanity: level completed")
	var reloaded: Node = load("res://src/shell/save_data.gd").new()
	reloaded.setup(3, SAVE_PATH)
	assert_eq(reloaded.completed[1], true, "win saved")
	assert_eq(s.results, [true] as Array[bool], "result shown once")
	reloaded.free()
	_dispose(s)
	DirAccess.remove_absolute(SAVE_PATH)


func test_crash_is_not_saved_as_a_win() -> void:
	var s := _screen(_crashing())
	_run_to_end(s)
	assert_eq(s._game.sim.phase, TrainSim.Phase.CRASHED, "sanity: level crashed")
	assert_eq(s.save.completed[1], false)
	assert_eq(s.results, [false] as Array[bool], "result shown once")
	_dispose(s)


func test_pause_request_from_the_game_pauses() -> void:
	var s := _screen(_winnable())
	s._game.pause_requested.emit()
	assert_eq(s.paused, true)
	assert_eq(_overlays(s), 1)
	_dispose(s)


func test_losing_focus_shows_the_pause_overlay() -> void:
	# The engine delivers these through propagate_notification(), and a node
	# refuses add_child() while that runs. Creating the overlay at that point
	# left the game paused with nothing on screen to resume it. Android commonly
	# sends the two together, which must still make a single overlay.
	var s := _screen(_winnable())
	s.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	s.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_eq(s.paused, true)
	assert_eq(_overlays(s), 1, "visible pause overlay")
	_dispose(s)


func test_can_pause_again_after_resume() -> void:
	var s := _screen(_winnable())
	s.show_pause()
	s._resume()
	assert_eq(s.paused, false, "resumed")
	assert_eq(_overlays(s), 0, "overlay gone")
	s.show_pause()
	assert_eq(s.paused, true, "second pause works")
	assert_eq(_overlays(s), 1, "overlay back")
	_dispose(s)


func test_pause_after_the_level_ended_is_a_noop() -> void:
	# The finish overlay is already queued. Pausing would stack it, with dead
	# buttons, on top of the pause overlay: a softlock.
	var s := _screen(_crashing())
	_run_to_end(s)
	s.show_pause()
	assert_eq(s.paused, false)
	assert_eq(_overlays(s), 0)
	_dispose(s)
