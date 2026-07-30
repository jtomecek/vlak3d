extends SceneTree

const TEST_DIR := "res://tests/"


func _init() -> void:
	var total_failures := 0
	var total_checks := 0
	for file in DirAccess.get_files_at(TEST_DIR):
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		if file == "test_case.gd" or file == "test_helpers.gd":
			continue
		var script: GDScript = load(TEST_DIR + file)
		for m in script.get_script_method_list():
			if not m.name.begins_with("test_"):
				continue
			var case: TestCase = script.new()
			case.call(m.name)
			total_checks += case.checks
			for f in case.failures:
				push_error("%s.%s: %s" % [file, m.name, f])
			total_failures += case.failures.size()
			print("%s %s.%s" % ["FAIL" if case.failures.size() else "ok  ", file, m.name])
	print("checks: %d  failures: %d" % [total_checks, total_failures])
	quit(1 if total_failures > 0 else 0)
