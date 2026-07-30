extends SceneTree

const TEST_DIR := "res://tests/"
const NOT_TESTS := ["test_case.gd", "test_helpers.gd"]


func _init() -> void:
	var total_failures := 0
	var total_checks := 0
	var files_found := 0
	var tests_found := 0
	for file in DirAccess.get_files_at(TEST_DIR):
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		if file in NOT_TESTS:
			continue
		files_found += 1
		var script: GDScript = load(TEST_DIR + file)
		if script == null:
			# A parse error must fail the run, never be skipped silently.
			push_error("%s: failed to load or parse" % file)
			print("FAIL %s (failed to load or parse)" % file)
			total_failures += 1
			continue
		var in_file := 0
		for m in script.get_script_method_list():
			if not m.name.begins_with("test_"):
				continue
			in_file += 1
			tests_found += 1
			var case: TestCase = script.new()
			case.call(m.name)
			total_checks += case.checks
			for f in case.failures:
				push_error("%s.%s: %s" % [file, m.name, f])
			total_failures += case.failures.size()
			print("%s %s.%s" % ["FAIL" if case.failures.size() else "ok  ", file, m.name])
		if in_file == 0:
			push_error("%s: no test_* methods" % file)
			print("FAIL %s (no test_* methods)" % file)
			total_failures += 1
	if files_found == 0:
		push_error("no test files discovered in %s" % TEST_DIR)
		print("FAIL: no test files discovered in %s" % TEST_DIR)
		total_failures += 1
	print("files: %d  tests: %d  checks: %d  failures: %d"
			% [files_found, tests_found, total_checks, total_failures])
	quit(1 if total_failures > 0 else 0)
