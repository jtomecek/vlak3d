extends TestCase

const TEST_PATH := "user://test_levels_db.json"


func _valid_level_dict() -> Dictionary:
	return {
		"walls": [[0, 0], [1, 0]],
		"items": [[3, 4, "A"], [5, 6, "R"]],
		"start": [2, 2],
		"heading": [1, 0],
		"gate": [10, 5],
		"solution": "RRDD",
		"password": "START",
	}


func _write(text: String) -> void:
	var f := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _db() -> Node:
	return load("res://src/shell/levels_db.gd").new()


func test_valid_load_populates_levels_with_no_error() -> void:
	_write(JSON.stringify({"levels": [_valid_level_dict(), _valid_level_dict()]}))
	var db := _db()
	db.load_levels(TEST_PATH)
	assert_eq(db.load_error, "")
	assert_eq(db.levels.size(), 2)
	db.free()


func test_missing_file_sets_load_error_and_leaves_levels_empty() -> void:
	DirAccess.remove_absolute(TEST_PATH)
	var db := _db()
	db.load_levels(TEST_PATH)
	assert_true(db.load_error != "", "missing file must set load_error")
	assert_eq(db.levels.size(), 0)
	db.free()


func test_malformed_json_sets_load_error_and_leaves_levels_empty() -> void:
	_write("{not json")
	var db := _db()
	db.load_levels(TEST_PATH)
	assert_true(db.load_error != "", "malformed JSON must set load_error")
	assert_eq(db.levels.size(), 0)
	db.free()


func test_document_without_levels_array_sets_load_error_and_leaves_levels_empty() -> void:
	_write(JSON.stringify({"not_levels": 5}))
	var db := _db()
	db.load_levels(TEST_PATH)
	assert_true(db.load_error != "", "missing \"levels\" array must set load_error")
	assert_eq(db.levels.size(), 0)
	db.free()


func test_levels_value_not_an_array_sets_load_error_and_leaves_levels_empty() -> void:
	_write(JSON.stringify({"levels": "nope"}))
	var db := _db()
	db.load_levels(TEST_PATH)
	assert_true(db.load_error != "", "non-array \"levels\" must set load_error")
	assert_eq(db.levels.size(), 0)
	db.free()
