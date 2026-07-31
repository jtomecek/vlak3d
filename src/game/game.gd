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
var level_number := 1  # set by the shell in Task 11; the dev _ready block sets it to 1

var _accum := -START_DELAY
var _world: Node3D
var _done := false
var _train_view: TrainView
var _hud: Hud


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
	pass  # implemented in Task 11 (needs GameOverlay)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_LEFT, KEY_A:
				sim.queue_turn(TrainSim.TURN_LEFT)
			KEY_RIGHT, KEY_D:
				sim.queue_turn(TrainSim.TURN_RIGHT)


# TODO(task 11 - replace-me): temporary scaffolding so game.tscn is runnable
# before the real shell exists. Task 11 replaces this with shell-driven startup.
func _ready() -> void:
	if get_parent() == get_tree().root and level == null:
		var f := FileAccess.open("res://data/levels.json", FileAccess.READ)
		var doc: Dictionary = JSON.parse_string(f.get_as_text())
		level_number = 1
		start_level(LevelData.from_dict(doc["levels"][0]))
