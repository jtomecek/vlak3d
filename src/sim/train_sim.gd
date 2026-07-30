class_name TrainSim
extends RefCounted

enum Phase { RUNNING, CRASHED, COMPLETE }

const TICK_SECONDS := 0.165
const TURN_LEFT := -1
const TURN_RIGHT := 1
const MAX_QUEUE := 2

var walls := {}
var items := {}
var gate := Vector2i.ZERO
var gate_open := false

var segments: Array[Vector2i] = []
var segment_items: Array[String] = []
var heading := Vector2i.RIGHT
var phase: int = Phase.RUNNING

var _turn_queue: Array[int] = []


func load_level(ld: LevelData) -> void:
	walls = ld.walls.duplicate()
	items = ld.items.duplicate()
	gate = ld.gate
	gate_open = false
	segments = [ld.start] as Array[Vector2i]
	segment_items = []
	heading = ld.heading
	phase = Phase.RUNNING
	_turn_queue = []


func queue_turn(turn: int) -> void:
	if phase != Phase.RUNNING:
		return
	if _turn_queue.size() < MAX_QUEUE:
		_turn_queue.append(turn)


static func rotated(dir: Vector2i, turn: int) -> Vector2i:
	if turn == TURN_RIGHT:
		return Vector2i(-dir.y, dir.x)
	return Vector2i(dir.y, -dir.x)


func remaining_items() -> int:
	return items.size()


func _is_wall(c: Vector2i) -> bool:
	if c.x < 0 or c.x >= LevelData.WIDTH or c.y < 0 or c.y >= LevelData.HEIGHT:
		return true
	return walls.has(c)


func tick() -> void:
	if phase != Phase.RUNNING:
		return
	if not _turn_queue.is_empty():
		heading = TrainSim.rotated(heading, _turn_queue.pop_front())
	var next := segments[0] + heading
	if _is_wall(next) or (next == gate and not gate_open):
		phase = Phase.CRASHED
		return
	# Tail cell is vacated this tick, so exclude it from the body check.
	if segments.slice(0, segments.size() - 1).has(next):
		phase = Phase.CRASHED
		return
	if next == gate and gate_open:
		segments.push_front(next)
		phase = Phase.COMPLETE
		return
	var grew := items.has(next)
	if grew:
		segment_items.append(items[next])
		items.erase(next)
		if items.is_empty():
			gate_open = true
	segments.push_front(next)
	if not grew:
		segments.pop_back()
