class_name Game
extends Node3D

signal ticked
signal finished(won: bool)

const START_DELAY := 1.0  # seconds of runway before the first tick; the first
                           # tick itself lands at START_DELAY + TICK_SECONDS

var sim := TrainSim.new()
var level: LevelData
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


func _process(delta: float) -> void:
	if level == null or _done:
		return
	_accum += delta
	while _accum >= TrainSim.TICK_SECONDS and not _done:
		_accum -= TrainSim.TICK_SECONDS
		_step()
	tick_alpha = clampf(_accum / TrainSim.TICK_SECONDS, 0.0, 1.0) if _accum > 0.0 else 0.0


func _step() -> void:
	prev_segments = sim.segments.duplicate()
	prev_heading = sim.heading
	sim.tick()
	_sync_world()
	ticked.emit()
	if sim.phase != TrainSim.Phase.RUNNING:
		_done = true
		finished.emit(sim.phase == TrainSim.Phase.COMPLETE)


func _sync_world() -> void:
	for child in _world.get_children():
		var n := String(child.name)
		if n.begins_with("item_"):
			var parts := n.split("_")
			child.visible = sim.items.has(Vector2i(int(parts[1]), int(parts[2])))
	_world.get_node("gate").set_open(sim.gate_open)


func show_pause() -> void:
	# Once the level has ended, the finish overlay is already queued behind a
	# short delay. Pausing now would let that overlay stack on top of the pause
	# overlay while the tree is paused - it inherits process mode, so its
	# buttons are dead, and it hides the working ones underneath. Softlock.
	if _done:
		return
	get_tree().paused = true
	_pause_overlay = GameOverlay.make("Paused", {
		"Resume": _resume,
		"Level select": func() -> void:
			get_tree().paused = false
			get_tree().change_scene_to_file("res://src/shell/level_select.tscn"),
	})
	_pause_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_pause_overlay)


func _resume() -> void:
	get_tree().paused = false
	_pause_overlay.queue_free()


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
	start_level(_levels_db().get_level(_session().level_index))
	finished.connect(_on_finished)


func _on_finished(won: bool) -> void:
	if not won:
		var tw := create_tween()
		for k in 6:
			tw.tween_property(_train_view, "position",
					Vector3(randf_range(-0.12, 0.12), 0.0, randf_range(-0.12, 0.12)), 0.05)
		tw.tween_property(_train_view, "position", Vector3.ZERO, 0.05)
	await get_tree().create_timer(0.8).timeout
	if won:
		_save().mark_complete(_session().level_index)
		var actions := {}
		if _session().level_index + 1 < _levels_db().count():
			actions["Next level"] = func() -> void:
				_session().level_index += 1
				get_tree().reload_current_scene()
		actions["Level select"] = func() -> void:
			get_tree().change_scene_to_file("res://src/shell/level_select.tscn")
		add_child(GameOverlay.make("Level %d complete!" % level_number, actions))
	else:
		add_child(GameOverlay.make("Crashed!", {
			"Restart": func() -> void: get_tree().reload_current_scene(),
			"Level select": func() -> void:
				get_tree().change_scene_to_file("res://src/shell/level_select.tscn"),
		}))
