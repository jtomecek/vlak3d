class_name WorldBuilder
extends RefCounted

const CELL_SIZE := 2.0
const WALL_HEIGHT := 2.4

# World-space size (in metres) of an item billboard as it sits in a corridor.
const ITEM_WORLD_SIZE := 0.9
# Height above the floor of the billboard's centre.
const ITEM_WORLD_Y := 0.85

# The original's 19 item types, letter -> a colour used by the minimap dots.
# (The pickups themselves are the extracted pixel-art sprites in
# res://assets/items/<letter>.png; see item_texture()/item_material() below.)
const ITEM_STYLES := {
	"A": Color("55ffff"),  # crystal
	"B": Color("ffdd00"),  # crown
	"C": Color("22aa22"),  # tree
	"D": Color("ff3333"),  # apple
	"E": Color("ffffff"),  # cow
	"F": Color("dd0044"),  # cherries
	"G": Color("3388ff"),  # pond
	"H": Color("ffcc44"),  # giraffe
	"I": Color("ffaacc"),  # ice cream
	"J": Color("ff88bb"),  # cake
	"K": Color("999999"),  # computer
	"L": Color("ff5500"),  # car
	"M": Color("ff44ff"),  # balloon
	"N": Color("ccaa00"),  # alarm clock
	"O": Color("aaaacc"),  # elephant
	"P": Color("aa0055"),  # wine
	"Q": Color("ffee66"),  # money
	"R": Color("cccccc"),  # plane
	"S": Color("55ff55"),  # Lemming
}

# Per-letter caches so every pickup of the same kind - in the corridor and as
# wagon cargo in train_view.gd - shares one Texture2D and one Material
# instead of paying for a fresh resource per instance.
static var _item_textures: Dictionary = {}
static var _item_materials: Dictionary = {}
static var _item_quad_mesh: QuadMesh


static func cell_center(c: Vector2i) -> Vector3:
	return Vector3(c.x * CELL_SIZE, 0.0, c.y * CELL_SIZE)


static func item_texture(letter: String) -> Texture2D:
	if not _item_textures.has(letter):
		_item_textures[letter] = load("res://assets/items/%s.png" % letter)
	return _item_textures[letter]


static func item_material(letter: String) -> StandardMaterial3D:
	if not _item_materials.has(letter):
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = item_texture(letter)
		# Pixel art: nearest filtering only, or the 8x-upscaled sprites blur.
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		# The sprites are hard-edged (fully opaque or fully transparent), so a
		# scissor cutout avoids any blended-edge sorting artifacts between
		# overlapping billboards.
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.5
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_item_materials[letter] = mat
	return _item_materials[letter]


static func _item_quad() -> QuadMesh:
	if _item_quad_mesh == null:
		_item_quad_mesh = QuadMesh.new()
		_item_quad_mesh.size = Vector2.ONE
	return _item_quad_mesh


# A camera-facing, nearest-filtered pixel-art billboard for an item letter -
# Doom-pickup style. `size` is the on-screen edge length in world metres.
# The quad mesh and the letter's material are both shared singletons, so
# many pickups (and every wagon's cargo) cost one extra draw call each, not
# one extra mesh/material each.
static func make_item_sprite(letter: String, size: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _item_quad()
	mi.material_override = item_material(letter)
	mi.scale = Vector3(size, size, size)
	return mi


static func _colored(mesh: Mesh, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.8
	mi.material_override = mat
	return mi


static func build(ld: LevelData) -> Node3D:
	var root := Node3D.new()
	root.name = "world"

	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(LevelData.WIDTH * CELL_SIZE + 8.0, LevelData.HEIGHT * CELL_SIZE + 8.0)
	var ground := _colored(ground_mesh, Color("3a5f3a"))
	ground.position = cell_center(Vector2i(LevelData.WIDTH / 2, LevelData.HEIGHT / 2))
	ground.position.y = -0.05
	root.add_child(ground)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -30.0, 0.0)
	root.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("87b5d5")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.65, 0.7)
	root.add_child(env)

	for c: Vector2i in ld.walls:
		var box := BoxMesh.new()
		box.size = Vector3(CELL_SIZE, WALL_HEIGHT, CELL_SIZE)
		var wall := _colored(box, Color("8a4a2a"))
		wall.position = cell_center(c) + Vector3(0.0, WALL_HEIGHT / 2.0, 0.0)
		root.add_child(wall)

	for c: Vector2i in ld.items:
		var letter: String = ld.items[c]
		var item := make_item_sprite(letter, ITEM_WORLD_SIZE)
		item.name = "item_%d_%d" % [c.x, c.y]
		item.position = cell_center(c) + Vector3(0.0, ITEM_WORLD_Y, 0.0)
		root.add_child(item)

	var gate := _build_gate()
	gate.name = "gate"
	gate.position = cell_center(ld.gate)
	root.add_child(gate)
	return root


static func _build_gate() -> Node3D:
	var gate := Node3D.new()
	gate.set_script(load("res://src/game/gate_view.gd"))
	var gold := Color("d5a500")
	for side in [-1.0, 1.0]:
		var post := BoxMesh.new()
		post.size = Vector3(0.3, WALL_HEIGHT, 0.3)
		var pillar := _colored(post, gold)
		pillar.position = Vector3(0.0, WALL_HEIGHT / 2.0, side * CELL_SIZE * 0.45)
		gate.add_child(pillar)
	var top := BoxMesh.new()
	top.size = Vector3(0.3, 0.3, CELL_SIZE)
	var beam := _colored(top, gold)
	beam.position = Vector3(0.0, WALL_HEIGHT, 0.0)
	gate.add_child(beam)
	var bar_mesh := BoxMesh.new()
	bar_mesh.size = Vector3(0.15, WALL_HEIGHT * 0.8, CELL_SIZE * 0.8)
	var bar := _colored(bar_mesh, gold.darkened(0.3))
	bar.name = "bar"
	bar.position = Vector3(0.0, WALL_HEIGHT * 0.4, 0.0)
	gate.add_child(bar)
	return gate
