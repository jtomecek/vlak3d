extends Node

var levels: Array[LevelData] = []
var load_error := ""


func _ready() -> void:
	var f := FileAccess.open("res://data/levels.json", FileAccess.READ)
	if f == null:
		load_error = "data/levels.json missing"
		return
	var doc: Dictionary = JSON.parse_string(f.get_as_text())
	for i in doc["levels"].size():
		var ld := LevelData.from_dict(doc["levels"][i])
		var err := ld.validate()
		if err != "":
			load_error = "level %d: %s" % [i + 1, err]
			push_error(load_error)
			return
		levels.append(ld)
	Save.setup(levels.size())


func count() -> int:
	return levels.size()


func get_level(i: int) -> LevelData:
	return levels[i]
