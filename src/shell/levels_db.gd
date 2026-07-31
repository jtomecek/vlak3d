extends Node

var levels: Array[LevelData] = []
var load_error := ""


func _ready() -> void:
	load_levels()
	if load_error == "":
		# Referenced via get_node() rather than the bare autoload identifier:
		# tests instantiate this script directly with load(...).new() (see
		# tests/test_levels_db.gd), and under that path GDScript's compile-time
		# resolution of bare autoload identifiers is flaky in this headless
		# harness - the same issue documented on Game._session() et al.
		get_node("/root/Save").setup(levels.size())


func load_levels(path := "res://data/levels.json") -> void:
	levels = []
	load_error = ""
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		load_error = "%s missing" % path
		return
	var doc: Variant = JSON.parse_string(f.get_as_text())
	if typeof(doc) != TYPE_DICTIONARY or not doc.has("levels") \
			or typeof(doc["levels"]) != TYPE_ARRAY:
		load_error = "%s: malformed level data (expected a \"levels\" array)" % path
		push_error(load_error)
		return
	for i in doc["levels"].size():
		var ld := LevelData.from_dict(doc["levels"][i])
		var err := ld.validate()
		if err != "":
			load_error = "level %d: %s" % [i + 1, err]
			push_error(load_error)
			levels = []
			return
		levels.append(ld)


func count() -> int:
	return levels.size()


func get_level(i: int) -> LevelData:
	return levels[i]
