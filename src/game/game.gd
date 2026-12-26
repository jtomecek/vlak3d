class_name Game
extends Node3D

signal ticked
signal finished(won: bool)

const COUNTDOWN_STEPS := 3            # "3", "2", "1"
const COUNTDOWN_STEP_SECONDS := 0.6   # one line to retune the countdown pace
const START_DELAY := COUNTDOWN_STEP_SECONDS * COUNTDOWN_STEPS
		# Seconds of runway before the first tick, derived from the countdown
		# rather than a second hardcoded number: the visible 3-2-1 must finish
		# exactly when the train starts moving, and deriving one from the
		# other is the only way that can't drift out of sync. The first tick
		# itself lands at START_DELAY + tick_seconds.

var sim := TrainSim.new()
var level: LevelData
# Seconds per grid cell, i.e. how often _process() calls sim.tick(). This is
# presentation-layer pacing, not simulation state - TrainSim is tick-based and
# has no notion of wall-clock time. Defaults to TrainSim.TICK_SECONDS (the
# original 1993 cadence) so callers that skip _ready() - unit tests included -
# get the historical, well-understood pace unless they opt into something
# else. _ready() overwrites this from the player's saved difficulty before
# the level actually starts.
var tick_seconds := TrainSim.TICK_SECONDS
var tick_alpha := 0.0
var prev_segments: Array[Vector2i] = []
var prev_heading := Vector2i.RIGHT
var level_number := 1  # 1-based; set from Session.level_index in _ready

var _accum := -START_DELAY
var _world: Node3D
var _done := false
var _train_view: TrainView
var _hud: Hud
var _pause_overlay: GameOverlay
var _sfx: Sfx


func start_level(ld: LevelData) -> void:
	level = ld
	sim.load_level(ld)
	if _world:
		_world.queue_free()
	_world = WorldBuilder.build(ld)
	add_child(_world)
	prev_segments = sim.segments.duplicate()
	prev_heading = sim.heading
	_accum = -START_DELAY
	tick_alpha = 0.0
	_done = false
	if _train_view:
		_train_view.queue_free()
	_train_view = TrainView.new()
	add_child(_train_view)
	_train_view.setup(self)
	if _hud:
		_hud.queue_free()
	_hud = Hud.new()
	add_child(_hud)
	_hud.setup(self)
	if _sfx == null:
		_sfx = Sfx.new()
		add_child(_sfx)
		ticked.connect(_sfx.play_step)
	else:
		# Cuts off a still-playing crash rumble or complete warble from the
		# level this Game instance is restarting into (start_level can be
		# called again on the same node, e.g. in tests).
		_sfx.stop_all()


## Number to show in the pre-level countdown: 3, 2, 1 while still counting
## down, 0 once the runway has elapsed (the train is ticking or about to).
## Purely presentational - reads _accum but never writes it, so displaying it
## cannot perturb the tick cadence _accum drives. Freezes along with
## everything else while get_tree().paused, since it is only ever advanced by
## _process(delta), same as the tick accumulator itself.
func countdown_number() -> int:
	var elapsed := _accum + START_DELAY
	if elapsed >= START_DELAY:
		return 0
	return COUNTDOWN_STEPS - int(elapsed / COUNTDOWN_STEP_SECONDS)


func _process(delta: float) -> void:
	if level == null or _done:
		return
	_accum += delta
	# Cap the catch-up backlog at 3 ticks: a long frame (background resume, OS
	# hitch, GC pause) must not run a pile of blind ticks with no player input.
	# The tiny epsilon keeps the clamped value from landing exactly on a
	# tick-multiple float boundary, where repeated subtraction of
	# tick_seconds can round down and silently drop the last tick.
	_accum = minf(_accum, tick_seconds * 3.0 + 0.000001)
	while _accum >= tick_seconds and not _done:
		_accum -= tick_seconds
		_step()
	# Once _done, _step() has already settled tick_alpha (see below) - leave it
	# alone, or this leftover-accumulator recompute would immediately stomp it.
	if not _done:
		tick_alpha = clampf(_accum / tick_seconds, 0.0, 1.0) if _accum > 0.0 else 0.0


func _step() -> void:
	prev_segments = sim.segments.duplicate()
	prev_heading = sim.heading
	var items_before := sim.remaining_items()
	sim.tick()
	_sync_world()
	ticked.emit()
	if _sfx and sim.remaining_items() < items_before:
		_sfx.play_pickup()
	if sim.phase != TrainSim.Phase.RUNNING:
		_done = true
		if sim.phase == TrainSim.Phase.COMPLETE:
			# Settle the train cleanly on the gate rather than freezing at
			# whatever fraction the completing tick happened to leave in the
			# accumulator.
			tick_alpha = 1.0
			if _sfx:
				_sfx.play_complete()
		elif sim.phase == TrainSim.Phase.CRASHED:
			if _sfx:
				_sfx.play_crash()
		finished.emit(sim.phase == TrainSim.Phase.COMPLETE)


func _sync_world() -> void:
	for child in _world.get_children():
		var n := String(child.name)
		if n.begins_with("item_"):
			var parts := n.split("_")
			child.visible = sim.items.has(Vector2i(int(parts[1]), int(parts[2])))
	_world.get_node("gate").set_open(sim.gate_open)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, \
		NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_WM_GO_BACK_REQUEST:
			show_pause()


func show_pause() -> void:
	# Once the level has ended, the finish overlay is already queued behind a
	# short delay. Pausing now would let that overlay stack on top of the pause
	# overlay while the tree is paused - it inherits process mode, so its
	# buttons are dead, and it hides the working ones underneath. Softlock.
	# Also bail if a pause overlay is already up: _notification() routes four
	# distinct lifecycle notifications here, and Android commonly delivers
	# APPLICATION_FOCUS_OUT and APPLICATION_PAUSED together, so this must be
	# idempotent - a second call must not orphan a second GameOverlay behind
	# the first (unfreed, visible, and stuck once the first is resumed).
	if _done or _pause_overlay != null:
		return
	get_tree().paused = true
	_pause_overlay = GameOverlay.make("Paused", {
		"Resume": _resume,
		"Level select": func() -> void:
			if _sfx:
				_sfx.stop_all()
			get_tree().paused = false
			get_tree().change_scene_to_file("res://src/shell/level_select.tscn"),
	})
	_pause_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_pause_overlay)


func _resume() -> void:
	get_tree().paused = false
	_pause_overlay.queue_free()
	# Without this, the show_pause() reentrancy guard above would only ever
	# work once per level: _pause_overlay would keep pointing at a freed node
	# forever, so every later show_pause() call would see it as "already up"
	# and silently no-op instead of pausing again.
	_pause_overlay = null


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_LEFT, KEY_A:
				sim.queue_turn(TrainSim.TURN_LEFT)
			KEY_RIGHT, KEY_D:
				sim.queue_turn(TrainSim.TURN_RIGHT)


# Autoloads are looked up via get_node("/root/...") rather than by their bare
# global identifier. Game has a circular static-type dependency with TrainView
# and Hud (each holds a typed reference back to the other); under that
# circularity, referencing an autoload by its bare compiler-injected name makes
# GDScript's deferred placeholder-script resolution flaky - in the headless
# test harness it intermittently fails to resolve the identifier on the second
# and later `Game.new()` calls in a run (reproduced directly: same failure
# with only _ready() touching `Session`/`LevelsDb`, gone once resolved via
# get_node() instead). Looking the singletons up by path sidesteps that
# compile-time identifier resolution entirely and is exercised in production
# too, since Game is only ever entered via the real scene tree where the
# autoloads are always present under /root.
func _session() -> Node:
	return get_node("/root/Session")


func _levels_db() -> Node:
	return get_node("/root/LevelsDb")


func _save() -> Node:
	return get_node("/root/Save")


func _ready() -> void:
	level_number = _session().level_index + 1
	# Read once, when the level starts - see the tick_seconds field comment.
	# Save is a Node autoload (not something start_level() can reach on its
	# own; start_level() is also called directly by tests with no live
	# SceneTree), so the difficulty lookup happens here in _ready() rather
	# than inside start_level() itself.
	tick_seconds = Difficulty.seconds_per_cell(_save().difficulty_index)
	start_level(_levels_db().get_level(_session().level_index))
	finished.connect(_record_result)
	finished.connect(_on_finished)


# Separate from _on_finished() so the win reaches disk on the winning tick: the
# app may be closed during the pause before the finish overlay appears.
func _record_result(won: bool) -> void:
	if won:
		_save().mark_complete(_session().level_index)


func _on_finished(won: bool) -> void:
	if not won:
		var tw := create_tween()
		for k in 6:
			tw.tween_property(_train_view, "position",
					Vector3(randf_range(-0.12, 0.12), 0.0, randf_range(-0.12, 0.12)), 0.05)
		tw.tween_property(_train_view, "position", Vector3.ZERO, 0.05)
	await get_tree().create_timer(0.8).timeout
	if won:
		var actions := {}
		if _session().level_index + 1 < _levels_db().count():
			actions["Next level"] = func() -> void:
				if _sfx:
					_sfx.stop_all()
				_session().level_index += 1
				get_tree().reload_current_scene()
		actions["Level select"] = func() -> void:
			if _sfx:
				_sfx.stop_all()
			get_tree().change_scene_to_file("res://src/shell/level_select.tscn")
		add_child(GameOverlay.make("Level %d complete!" % level_number, actions))
	else:
		add_child(GameOverlay.make("Crashed!", {
			"Restart": func() -> void:
				if _sfx:
					_sfx.stop_all()
				get_tree().reload_current_scene(),
			"Level select": func() -> void:
				if _sfx:
					_sfx.stop_all()
				get_tree().change_scene_to_file("res://src/shell/level_select.tscn"),
		}))
