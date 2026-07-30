class_name TestLevels
extends RefCounted


static func bordered() -> LevelData:
	var ld := LevelData.new()
	for x in LevelData.WIDTH:
		for y in LevelData.HEIGHT:
			if x == 0 or y == 0 or x == LevelData.WIDTH - 1 or y == LevelData.HEIGHT - 1:
				ld.walls[Vector2i(x, y)] = true
	ld.start = Vector2i(5, 5)
	ld.heading = Vector2i.RIGHT
	ld.gate = Vector2i(18, 5)
	ld.walls.erase(ld.gate)
	return ld
