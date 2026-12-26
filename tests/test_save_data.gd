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


func test_save_with_wrong_element_types_does_not_throw() -> void:
	# Structurally valid JSON with the right top-level shape but a non-scalar
	# leaf. bool() on a Dictionary throws, which would abort setup() partway and
	# leave a half-populated list rather than the clean reset callers expect.
	# Any thrown error also fails the whole run via run_tests.sh's error net.
	var f := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	f.store_string('{"completed": [true, {"nested": 1}, [], "x", false]}')
	f.close()
	var s: Node = load("res://src/shell/save_data.gd").new()
	s.setup(5, TEST_PATH)
	assert_eq(s.completed[0], true, "leading valid entry is kept")
	assert_eq(s.completed[1], false, "non-scalar entry defaults to false")
	assert_eq(s.completed[2], false, "non-scalar entry defaults to false")
	assert_eq(s.completed.size(), 5, "list is fully sized, not truncated mid-loop")
	s.free()


func test_saving_never_modifies_the_old_file_in_place() -> void:
	# Truncating save.json and then writing it leaves a window where a kill
	# loses all progress. A handle opened on the old file before the save must
	# still see the complete old contents: the new save has to arrive by rename.
	var s := _fresh()
	s.mark_complete(0)
	var old_text := FileAccess.get_file_as_string(TEST_PATH)
	var old_file := FileAccess.open(TEST_PATH, FileAccess.READ)
	s.mark_complete(1)
	assert_eq(old_file.get_as_text(), old_text, "old save must stay intact until replaced")
	old_file.close()
	assert_true(FileAccess.get_file_as_string(TEST_PATH) != old_text, "new save is in place")
	assert_eq(FileAccess.file_exists(TEST_PATH + ".tmp"), false, "no temporary file left behind")
	s.free()
