extends TestCase

const TEST_PATH := "user://test_save_difficulty.json"


func _fresh_save() -> Node:
	DirAccess.remove_absolute(TEST_PATH)
	var s: Node = load("res://src/shell/save_data.gd").new()
	s.setup(5, TEST_PATH)
	return s


func test_three_tiers_with_exact_seconds_per_cell() -> void:
	assert_eq(Difficulty.TIERS.size(), 3, "three speed tiers")
	assert_eq(Difficulty.TIERS[0]["name"], "Relaxed")
	assert_eq(Difficulty.TIERS[0]["seconds_per_cell"], 0.28)
	assert_eq(Difficulty.TIERS[1]["name"], "Normal")
	assert_eq(Difficulty.TIERS[1]["seconds_per_cell"], 0.20)
	assert_eq(Difficulty.TIERS[2]["name"], "Original (1993)")
	assert_eq(Difficulty.TIERS[2]["seconds_per_cell"], 0.165)


func test_default_index_is_normal() -> void:
	assert_eq(Difficulty.DEFAULT_INDEX, 1)
	assert_eq(Difficulty.TIERS[Difficulty.DEFAULT_INDEX]["name"], "Normal")


func test_fastest_tier_equals_train_sim_original_tick() -> void:
	# "Original (1993)" must really be the authentic pace - this pins it
	# against TrainSim.TICK_SECONDS so the two can never silently drift apart.
	assert_eq(Difficulty.TIERS[2]["seconds_per_cell"], TrainSim.TICK_SECONDS)


func test_seconds_per_cell_and_name_for_lookup() -> void:
	assert_eq(Difficulty.seconds_per_cell(0), 0.28)
	assert_eq(Difficulty.seconds_per_cell(1), 0.20)
	assert_eq(Difficulty.seconds_per_cell(2), 0.165)
	assert_eq(Difficulty.name_for(2), "Original (1993)")


func test_sanitize_index_out_of_range_falls_back_to_normal() -> void:
	assert_eq(Difficulty.sanitize_index(99), Difficulty.DEFAULT_INDEX)
	assert_eq(Difficulty.sanitize_index(-1), Difficulty.DEFAULT_INDEX)


func test_sanitize_index_garbage_type_falls_back_to_normal() -> void:
	assert_eq(Difficulty.sanitize_index("banana"), Difficulty.DEFAULT_INDEX)
	assert_eq(Difficulty.sanitize_index(null), Difficulty.DEFAULT_INDEX)
	assert_eq(Difficulty.sanitize_index({"a": 1}), Difficulty.DEFAULT_INDEX)
	assert_eq(Difficulty.sanitize_index(1.5), Difficulty.DEFAULT_INDEX, "non-integral float is garbage")


func test_difficulty_round_trips_through_save_and_load() -> void:
	var s := _fresh_save()
	s.set_difficulty(2)
	assert_eq(s.difficulty_index, 2)
	s.free()
	var s2: Node = load("res://src/shell/save_data.gd").new()
	s2.setup(5, TEST_PATH)
	assert_eq(s2.difficulty_index, 2, "persisted across reload")
	s2.free()


func test_save_with_no_difficulty_key_loads_as_normal() -> void:
	# Backwards compatibility: a save written before this feature existed has
	# no "difficulty" key at all.
	var f := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	f.store_string('{"completed": [true, false, false, false, false]}')
	f.close()
	var s: Node = load("res://src/shell/save_data.gd").new()
	s.setup(5, TEST_PATH)
	assert_eq(s.difficulty_index, Difficulty.DEFAULT_INDEX, "missing key falls back to Normal")
	assert_eq(s.completed[0], true, "level progress still loads normally")
	s.free()


func test_save_with_garbage_difficulty_value_falls_back_to_normal() -> void:
	var f := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	f.store_string('{"completed": [false, false, false, false, false], "difficulty": 999}')
	f.close()
	var s: Node = load("res://src/shell/save_data.gd").new()
	s.setup(5, TEST_PATH)
	assert_eq(s.difficulty_index, Difficulty.DEFAULT_INDEX, "out-of-range stored value falls back to Normal")
	s.free()


func test_save_with_non_numeric_difficulty_value_falls_back_to_normal() -> void:
	var f := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	f.store_string('{"completed": [false, false, false, false, false], "difficulty": "fast"}')
	f.close()
	var s: Node = load("res://src/shell/save_data.gd").new()
	s.setup(5, TEST_PATH)
	assert_eq(s.difficulty_index, Difficulty.DEFAULT_INDEX, "non-numeric stored value falls back to Normal, no crash")
	s.free()
