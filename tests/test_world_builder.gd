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


func test_item_texture_loads_for_all_19_letters() -> void:
	# A missing sprite would crash a real level at load time - 24 of the 50
	# levels contain the Lemming (S) alone. Pin every letter resolves.
	for i in 19:  # A..S
		var letter := char("A".unicode_at(0) + i)
		var tex := WorldBuilder.item_texture(letter)
		assert_true(tex != null, "missing texture for %s" % letter)
		assert_true(tex is Texture2D, "texture for %s should be a Texture2D" % letter)


func test_item_material_is_shared_per_letter() -> void:
	var a1 := WorldBuilder.item_material("A")
	var a2 := WorldBuilder.item_material("A")
	assert_true(a1 == a2, "same letter must reuse the same material instance")


func test_make_item_sprite_uses_nearest_filtered_material() -> void:
	var sprite := WorldBuilder.make_item_sprite("B", 0.9)
	var mat: StandardMaterial3D = sprite.material_override
	assert_eq(mat.texture_filter, BaseMaterial3D.TEXTURE_FILTER_NEAREST, "pixel art must not blur")
	assert_eq(mat.albedo_texture, WorldBuilder.item_texture("B"), "sprite reuses the shared texture")
	sprite.free()
