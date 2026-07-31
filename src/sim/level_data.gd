class_name LevelData
extends RefCounted

const WIDTH := 20
const HEIGHT := 12

var walls := {}
var items := {}
var start := Vector2i.ZERO
var heading := Vector2i.RIGHT
var gate := Vector2i.ZERO
var solution := ""
var password := ""


static func from_dict(d: Dictionary) -> LevelData:
	var ld := LevelData.new()
	for w: Array in d.get("walls", []):
		ld.walls[Vector2i(int(w[0]), int(w[1]))] = true
	for it: Array in d.get("items", []):
		ld.items[Vector2i(int(it[0]), int(it[1]))] = String(it[2])
	var s: Array = d.get("start", [0, 0])
	ld.start = Vector2i(int(s[0]), int(s[1]))
	var h: Array = d.get("heading", [1, 0])
	ld.heading = Vector2i(int(h[0]), int(h[1]))
	var g: Array = d.get("gate", [0, 0])
	ld.gate = Vector2i(int(g[0]), int(g[1]))
	ld.solution = d.get("solution", "")
	ld.password = d.get("password", "")
	return ld


func _in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.x < WIDTH and c.y >= 0 and c.y < HEIGHT


func validate() -> String:
	const DIRS: Array[Vector2i] = [
		Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT,
	]
	if not _in_bounds(start):
		return "start out of bounds: %s" % start
	if not _in_bounds(gate):
		return "gate out of bounds: %s" % gate
	if walls.has(start):
		return "start on wall: %s" % start
	if walls.has(gate):
		return "gate on wall: %s" % gate
	if start == gate:
		return "start equals gate"
	if not DIRS.has(heading):
		return "invalid heading: %s" % heading
	for c: Vector2i in walls:
		if not _in_bounds(c):
			return "wall out of bounds: %s" % c
	for c: Vector2i in items:
		if not _in_bounds(c):
			return "item out of bounds: %s" % c
		if walls.has(c) or c == start or c == gate:
			return "item on occupied cell: %s" % c
		var letter: String = items[c]
		if letter.length() != 1 or letter < "A" or letter > "S":
			return "item letter outside A-S: %s" % letter
	return ""
