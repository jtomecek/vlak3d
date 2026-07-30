extends TestCase


func test_all_levels_load_and_validate() -> void:
	var f := FileAccess.open("res://data/levels.json", FileAccess.READ)
	assert_true(f != null, "data/levels.json missing")
	if f == null:
		return
	var doc: Dictionary = JSON.parse_string(f.get_as_text())
	assert_eq(doc["tick_seconds"], 0.165)
	var levels: Array = doc["levels"]
	assert_eq(levels.size(), 50, "level count")
	for i in levels.size():
		var ld := LevelData.from_dict(levels[i])
		assert_eq(ld.validate(), "", "level %d invalid" % (i + 1))
		assert_true(ld.solution.length() > 0, "level %d has no solution" % (i + 1))
		assert_true(ld.items.size() > 0, "level %d has no items" % (i + 1))
		assert_eq(ld.password.length(), 5, "level %d password" % (i + 1))
		for c: Vector2i in ld.items:
			var letter: String = ld.items[c]
			assert_true(letter >= "A" and letter <= "S",
					"level %d: item letter %s outside A-S" % [i + 1, letter])


func test_first_level_is_not_the_demo_scene() -> void:
	# Scene 0 in VLAK.SCN is the demo title screen (password DEMOS); level 1 is GOLEM.
	var f := FileAccess.open("res://data/levels.json", FileAccess.READ)
	if f == null:
		assert_true(false, "data/levels.json missing")
		return
	var doc: Dictionary = JSON.parse_string(f.get_as_text())
	assert_eq(LevelData.from_dict(doc["levels"][0]).password, "GOLEM")
