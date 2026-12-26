extends Node

var completed: Array[bool] = []
var difficulty_index := Difficulty.DEFAULT_INDEX
var _path := "user://save.json"


func setup(level_count: int, path := "user://save.json") -> void:
	_path = path
	completed = []
	completed.resize(level_count)
	completed.fill(false)
	difficulty_index = Difficulty.DEFAULT_INDEX
	var f := FileAccess.open(_path, FileAccess.READ)
	if f == null:
		return
	var doc: Variant = JSON.parse_string(f.get_as_text())
	if typeof(doc) != TYPE_DICTIONARY or typeof(doc.get("completed")) != TYPE_ARRAY:
		return  # corrupt -> fresh state
	var arr: Array = doc["completed"]
	for i in mini(arr.size(), level_count):
		var v: Variant = arr[i]
		# Coerce scalars only. bool() on a Dictionary or Array throws, which
		# would abort setup() mid-loop and leave a half-populated progress list
		# - worse than the clean reset a corrupt file is supposed to produce.
		if typeof(v) in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT]:
			completed[i] = bool(v)
	# A save written before this feature existed has no "difficulty" key at
	# all - that must load cleanly as Normal, same as an out-of-range or
	# garbage value would. Difficulty.sanitize_index() covers both: doc.get()
	# supplies DEFAULT_INDEX for the missing-key case, and sanitize_index()
	# catches everything else (wrong type, negative, too large, non-integral).
	difficulty_index = Difficulty.sanitize_index(doc.get("difficulty", Difficulty.DEFAULT_INDEX))


func mark_complete(i: int) -> void:
	if i >= 0 and i < completed.size():
		completed[i] = true
	_persist()


func set_difficulty(i: int) -> void:
	difficulty_index = Difficulty.sanitize_index(i)
	_persist()


func _persist() -> void:
	# Write beside the save and rename over it. Writing in place truncates the
	# file first, so an app killed at that moment would lose all progress.
	var tmp := _path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("Save: failed to open %s for writing" % tmp)
		return
	var stored := f.store_string(
			JSON.stringify({"completed": completed, "difficulty": difficulty_index}))
	f.flush()
	stored = stored and f.get_error() == OK
	f.close()
	if not stored:
		push_error("Save: failed to write %s" % tmp)
		return
	var err := DirAccess.rename_absolute(tmp, _path)
	if err != OK:
		push_error("Save: failed to replace %s (error %d)" % [_path, err])


func is_unlocked(i: int) -> bool:
	if i == 0:
		return true
	return i > 0 and i < completed.size() and completed[i - 1]
