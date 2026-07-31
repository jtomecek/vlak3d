class_name WorldBuilder
extends RefCounted

const CELL_SIZE := 2.0
const WALL_HEIGHT := 2.4

# The original's 19 item types, letter -> [shape_index, color].
# Shapes: 0 box, 1 sphere, 2 prism, 3 cylinder, 4 capsule, 5 torus.
# Colors are a bright EGA-homage palette chosen to evoke each object.
const ITEM_STYLES := {
	"A": [2, Color("55ffff")],  # crystal
	"B": [3, Color("ffdd00")],  # crown
	"C": [2, Color("22aa22")],  # tree
	"D": [1, Color("ff3333")],  # apple
	"E": [0, Color("ffffff")],  # cow
	"F": [1, Color("dd0044")],  # cherry
	"G": [5, Color("3388ff")],  # pond
	"H": [0, Color("ffcc44")],  # giraffe
	"I": [4, Color("ffaacc")],  # ice cream
	"J": [3, Color("ff88bb")],  # cake
	"K": [0, Color("999999")],  # computer
	"L": [0, Color("ff5500")],  # car
	"M": [1, Color("ff44ff")],  # balloon
	"N": [3, Color("ccaa00")],  # alarm clock
	"O": [0, Color("aaaacc")],  # elephant
	"P": [3, Color("aa0055")],  # wine
	"Q": [5, Color("ffee66")],  # money
	"R": [2, Color("cccccc")],  # plane
	"S": [4, Color("55ff55")],  # Lemming
}


static func cell_center(c: Vector2i) -> Vector3:
	return Vector3(c.x * CELL_SIZE, 0.0, c.y * CELL_SIZE)


static func mesh_for(shape_index: int) -> Mesh:
	match shape_index:
		0: return BoxMesh.new()
		1: return SphereMesh.new()
		2: return PrismMesh.new()
		3: return CylinderMesh.new()
		4: return CapsuleMesh.new()
		_: return TorusMesh.new()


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
		var style: Array = ITEM_STYLES[ld.items[c]]
		var item := _colored(mesh_for(style[0]), style[1])
		item.name = "item_%d_%d" % [c.x, c.y]
		item.position = cell_center(c) + Vector3(0.0, 1.0, 0.0)
		item.scale = Vector3.ONE * 0.6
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
