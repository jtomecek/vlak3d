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
		completed[i] = bool(arr[i])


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
