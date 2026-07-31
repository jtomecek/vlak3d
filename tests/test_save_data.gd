extends TestCase

const TEST_PATH := "user://test_save.json"


func _fresh() -> Node:
	DirAccess.remove_absolute(TEST_PATH)
	var s: Node = load("res://src/shell/save_data.gd").new()
	s.setup(5, TEST_PATH)
	return s


func test_fresh_save_only_first_unlocked() -> void:
	var s := _fresh()
	assert_eq(s.is_unlocked(0), true)
	assert_eq(s.is_unlocked(1), false)
	assert_eq(s.highest_unlocked(), 0)
	s.free()


func test_complete_unlocks_next_and_persists() -> void:
	var s := _fresh()
	s.mark_complete(0)
	assert_eq(s.is_unlocked(1), true)
	s.free()
	var s2: Node = load("res://src/shell/save_data.gd").new()
	s2.setup(5, TEST_PATH)
	assert_eq(s2.completed[0], true, "persisted")
	assert_eq(s2.is_unlocked(1), true)
	s2.free()


func test_corrupt_save_resets() -> void:
	var f := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	f.store_string("{not json")
	f.close()
	var s: Node = load("res://src/shell/save_data.gd").new()
	s.setup(5, TEST_PATH)
	assert_eq(s.is_unlocked(0), true)
	assert_eq(s.is_unlocked(1), false)
	s.free()
