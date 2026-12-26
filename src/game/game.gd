class_name Game
extends Node3D

signal ticked
signal finished(won: bool)
signal pause_requested  # the player pressed the HUD's pause button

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
# original 1993 cadence), so tests get the historical, well-understood pace
# unless they opt into something else. The owner sets this to the player's
# chosen speed before calling start_level().
var tick_seconds := TrainSim.TICK_SECONDS
var tick_alpha := 0.0
var prev_segments: Array[Vector2i] = []
var prev_heading := Vector2i.RIGHT
var level_number := 1  # 1-based; set by the owner before start_level()

var _accum := -START_DELAY
var _world: Node3D
var _done := false
var _train_view: TrainView
var _hud: Hud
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


## True once the train has crashed or completed the level.
func is_over() -> bool:
	return _done


## Shakes the cab. For the owner to call after a crash; needs a live tree.
func shake() -> void:
	var tw := create_tween()
	for k in 6:
		tw.tween_property(_train_view, "position",
				Vector3(randf_range(-0.12, 0.12), 0.0, randf_range(-0.12, 0.12)), 0.05)
	tw.tween_property(_train_view, "position", Vector3.ZERO, 0.05)


func stop_sounds() -> void:
	if _sfx:
		_sfx.stop_all()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_LEFT, KEY_A:
				sim.queue_turn(TrainSim.TURN_LEFT)
			KEY_RIGHT, KEY_D:
				sim.queue_turn(TrainSim.TURN_RIGHT)
