extends TestCase


func test_cell_center() -> void:
	assert_eq(WorldBuilder.cell_center(Vector2i(0, 0)), Vector3.ZERO)
	assert_eq(WorldBuilder.cell_center(Vector2i(3, 2)), Vector3(6.0, 0.0, 4.0))


func test_item_styles_cover_all_19_letters() -> void:
	for i in 19:  # A..S
		var letter := char("A".unicode_at(0) + i)
		assert_true(WorldBuilder.ITEM_STYLES.has(letter), "missing style for %s" % letter)
	assert_eq(WorldBuilder.ITEM_STYLES.size(), 19, "no styles beyond A-S")


func test_build_creates_expected_nodes() -> void:
	var ld := TestLevels.bordered()
	ld.items[Vector2i(7, 5)] = "A"
	var root := WorldBuilder.build(ld)
	assert_true(root.has_node("gate"), "gate node")
	assert_true(root.has_node("item_7_5"), "item node")
	root.free()
