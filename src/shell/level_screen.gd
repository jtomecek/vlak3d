class_name LevelScreen
extends Node

## Plays the level in Session.level_index. Owns everything around a running
## Game: which level and speed, saving a win, pause, the end overlays and scene
## changes. Game itself knows nothing about the shell; it only emits signals.

const LEVEL_SELECT := "res://src/shell/level_select.tscn"
const RESULT_DELAY := 0.8  # seconds between the end of a level and its overlay

var _game: Game
var _pause_overlay: GameOverlay


func _ready() -> void:
	_start()


func _start() -> void:
	var index: int = _session().level_index
	_game = Game.new()
	_game.level_number = index + 1
	_game.tick_seconds = Difficulty.seconds_per_cell(_save().difficulty_index)
	add_child(_game)
	_game.pause_requested.connect(show_pause)
	_game.finished.connect(_on_finished)
	_game.start_level(_levels_db().get_level(index))
	# Built now and only shown by show_pause(): the engine reports a lost focus
	# through propagate_notification(), during which add_child() is refused.
	_pause_overlay = GameOverlay.make("Paused", {
		"Resume": _resume,
		"Level select": _to_level_select,
	})
	_pause_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	_pause_overlay.hide()
	add_child(_pause_overlay)


func _on_finished(won: bool) -> void:
	if won:
		# Save before the delay below: the app may be closed during it.
		_save().mark_complete(_session().level_index)
	_show_result_after_pause(won)


func _show_result_after_pause(won: bool) -> void:
	if not won:
		_game.shake()
	await get_tree().create_timer(RESULT_DELAY).timeout
	var actions := {}
	if not won:
		actions["Restart"] = _reload
	elif _session().level_index + 1 < _levels_db().count():
		actions["Next level"] = func() -> void:
			_session().level_index += 1
			_reload()
	actions["Level select"] = _to_level_select
	var message := "Level %d complete!" % _game.level_number if won else "Crashed!"
	add_child(GameOverlay.make(message, actions))


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, \
		NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_WM_GO_BACK_REQUEST:
			show_pause()


func show_pause() -> void:
	# Once the level has ended, the finish overlay is already queued behind a
	# short delay. Pausing now would freeze it - it inherits process mode, so
	# its buttons would be dead - while it covers the pause overlay. Softlock.
	if _pause_overlay == null or _game.is_over():
		return
	_set_paused(true)
	_pause_overlay.show()


func _resume() -> void:
	_set_paused(false)
	_pause_overlay.hide()


func _reload() -> void:
	_game.stop_sounds()
	get_tree().reload_current_scene()


func _to_level_select() -> void:
	_game.stop_sounds()
	_set_paused(false)
	get_tree().change_scene_to_file(LEVEL_SELECT)


func _set_paused(paused: bool) -> void:
	get_tree().paused = paused


# Autoloads are looked up by path rather than by their bare names: the tests
# load this script directly, and bare autoload names do not resolve reliably
# in the headless harness. These are also the tests' override points.
func _session() -> Node:
	return get_node("/root/Session")


func _levels_db() -> Node:
	return get_node("/root/LevelsDb")


func _save() -> Node:
	return get_node("/root/Save")
