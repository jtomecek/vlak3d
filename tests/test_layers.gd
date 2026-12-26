extends TestCase

# Layers see only downwards: shell -> game -> sim.
const SHELL := ["/root/", "src/shell", "change_scene", "GameOverlay", "Difficulty", "LevelScreen",
		"LevelsDb", "Session", "Save"]
const GAME := ["src/game", "Game", "Hud", "TrainView", "WorldBuilder", "Minimap", "Sfx"]


func _check(dir: String, forbidden: Array) -> void:
	var scanned := 0
	var offenders: Array[String] = []
	for file in DirAccess.get_files_at(dir):
		if not file.ends_with(".gd"):
			continue
		scanned += 1
		var number := 0
		for line in FileAccess.get_file_as_string(dir + file).split("\n"):
			number += 1
			var code := line.get_slice("#", 0)
			for word: String in forbidden:
				if code.contains(word):
					offenders.append("%s:%d %s" % [file, number, word])
	assert_eq(offenders, [] as Array[String], "uses a higher layer")
	assert_true(scanned > 0, "no scripts found in %s" % dir)


func test_game_does_not_use_the_shell() -> void:
	_check("res://src/game/", SHELL)


func test_sim_does_not_use_the_game_or_the_shell() -> void:
	_check("res://src/sim/", SHELL + GAME)
