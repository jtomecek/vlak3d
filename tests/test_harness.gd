extends TestCase


func test_harness_runs() -> void:
	assert_eq(1 + 1, 2)
	assert_true(true)


func test_global_class_name_resolves() -> void:
	# TestCase is referenced here by its global class_name, not by path.
	var probe: TestCase = TestCase.new()
	assert_true(probe != null, "global class_name resolved")
