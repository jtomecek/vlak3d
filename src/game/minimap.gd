class_name Minimap
extends Control

const CELL_PX := 7

var _sim: TrainSim


static func map_color(kind: String) -> Color:
	match kind:
		"wall": return Color(0.55, 0.35, 0.2)
		"gate_closed": return Color(0.5, 0.4, 0.0)
		"gate_open": return Color(1.0, 0.85, 0.1)
		"head": return Color(1.0, 0.2, 0.2)
		"wagon": return Color(0.2, 0.45, 1.0)
		_: return Color.TRANSPARENT


func setup(sim: TrainSim) -> void:
	_sim = sim
	custom_minimum_size = Vector2(LevelData.WIDTH * CELL_PX, LevelData.HEIGHT * CELL_PX)


func _rect(c: Vector2i) -> Rect2:
	return Rect2(c.x * CELL_PX, c.y * CELL_PX, CELL_PX - 1, CELL_PX - 1)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _sim == null:
		return
	draw_rect(Rect2(Vector2.ZERO, custom_minimum_size), Color(0.0, 0.0, 0.0, 0.55))
	for c: Vector2i in _sim.walls:
		draw_rect(_rect(c), Minimap.map_color("wall"))
	for c: Vector2i in _sim.items:
		var style: Array = WorldBuilder.ITEM_STYLES[_sim.items[c]]
		draw_rect(_rect(c), style[1])
	draw_rect(_rect(_sim.gate),
			Minimap.map_color("gate_open" if _sim.gate_open else "gate_closed"))
	for i in range(_sim.segments.size() - 1, 0, -1):
		draw_rect(_rect(_sim.segments[i]), Minimap.map_color("wagon"))
	if _sim.segments.size() > 0:
		var head := _sim.segments[0]
		draw_rect(_rect(head), Minimap.map_color("head"))
		# heading arrow: small line from head center along heading
		var c := Vector2(_rect(head).get_center())
		draw_line(c, c + Vector2(_sim.heading) * CELL_PX * 0.9,
				Color.WHITE, 2.0)
