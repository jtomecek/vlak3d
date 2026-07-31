extends TestCase


func _valid_dict() -> Dictionary:
	return {
		"walls": [[0, 0], [1, 0]],
		"items": [[3, 4, "A"], [5, 6, "R"]],
		"start": [2, 2],
		"heading": [1, 0],
		"gate": [10, 5],
		"solution": "RRDD",
		"password": "START",
	}


func test_from_dict_parses_fields() -> void:
	var ld := LevelData.from_dict(_valid_dict())
	assert_true(ld.walls.has(Vector2i(0, 0)), "wall 0,0")
	assert_true(ld.walls.has(Vector2i(1, 0)), "wall 1,0")
	assert_eq(ld.items.get(Vector2i(3, 4)), "A")
	assert_eq(ld.items.get(Vector2i(5, 6)), "R")
	assert_eq(ld.start, Vector2i(2, 2))
	assert_eq(ld.heading, Vector2i(1, 0))
	assert_eq(ld.gate, Vector2i(10, 5))
	assert_eq(ld.solution, "RRDD")
	assert_eq(ld.password, "START")


func test_valid_level_validates() -> void:
	assert_eq(LevelData.from_dict(_valid_dict()).validate(), "")


func test_start_on_wall_invalid() -> void:
	var d := _valid_dict()
	d["start"] = [0, 0]
	assert_true(LevelData.from_dict(d).validate() != "", "start on wall must fail")


func test_out_of_bounds_gate_invalid() -> void:
	var d := _valid_dict()
	d["gate"] = [20, 5]
	assert_true(LevelData.from_dict(d).validate() != "", "gate out of bounds must fail")


func test_item_on_wall_invalid() -> void:
	var d := _valid_dict()
	d["items"] = [[0, 0, "A"]]
	assert_true(LevelData.from_dict(d).validate() != "", "item on wall must fail")


func test_bad_heading_invalid() -> void:
	var d := _valid_dict()
	d["heading"] = [1, 1]
	assert_true(LevelData.from_dict(d).validate() != "", "diagonal heading must fail")


func test_gate_on_wall_invalid() -> void:
	var d := _valid_dict()
	d["walls"] = [[10, 5]]
	assert_true(LevelData.from_dict(d).validate() != "", "gate on wall must fail")


func test_start_equals_gate_invalid() -> void:
	var d := _valid_dict()
	d["gate"] = d["start"]
	assert_true(LevelData.from_dict(d).validate() != "", "start equal to gate must fail")


func test_wall_out_of_bounds_invalid() -> void:
	var d := _valid_dict()
	d["walls"] = [[20, 0]]
	assert_true(LevelData.from_dict(d).validate() != "", "wall out of bounds must fail")


func test_item_out_of_bounds_invalid() -> void:
	var d := _valid_dict()
	d["items"] = [[20, 0, "A"]]
	assert_true(LevelData.from_dict(d).validate() != "", "item out of bounds must fail")


func test_item_letter_outside_a_to_s_invalid() -> void:
	var d := _valid_dict()
	d["items"] = [[3, 4, "Z"]]
	assert_true(LevelData.from_dict(d).validate() != "", "item letter outside A-S must fail")
