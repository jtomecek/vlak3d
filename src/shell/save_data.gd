extends Node

var completed: Array[bool] = []
var _path := "user://save.json"


func setup(level_count: int, path := "user://save.json") -> void:
	_path = path
	completed = []
	completed.resize(level_count)
	completed.fill(false)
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


func mark_complete(i: int) -> void:
	if i >= 0 and i < completed.size():
		completed[i] = true
	var f := FileAccess.open(_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"completed": completed}))
	f.close()


func is_unlocked(i: int) -> bool:
	if i == 0:
		return true
	return i > 0 and i < completed.size() and completed[i - 1]


func highest_unlocked() -> int:
	var h := 0
	for i in completed.size():
		if is_unlocked(i):
			h = i
	return h
