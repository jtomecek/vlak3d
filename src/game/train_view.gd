class_name TrainView
extends Node3D

const EYE_HEIGHT := 1.5
const LEAN := 0.05

# Visual layer carrying the player's own locomotive. Excluded from the cab
# camera because you are sitting inside that engine; see setup().
const LOCO_VISUAL_LAYER := 2

# Wagon proportions, in world metres. CELL_SIZE is 2.0, so these leave
# clearance on either side inside a corridor.
const WAGON_BODY_SIZE := Vector3(1.1, 0.42, 1.5)
const WAGON_WHEEL_RADIUS := 0.22
const WAGON_WHEEL_WIDTH := 0.12
const WAGON_CARGO_SIZE := 0.55

# Locomotive proportions - only glimpsed while cornering, so kept simple but
# shaped and coloured after the original: light blue upper body, dark navy
# chassis, red wheels, a yellow coupling rod, and a chimney with smoke.
const LOCO_BODY_SIZE := Vector3(1.15, 0.55, 1.7)
const LOCO_CHASSIS_SIZE := Vector3(1.2, 0.25, 1.85)
const LOCO_WHEEL_RADIUS := 0.26
const LOCO_WHEEL_WIDTH := 0.14
const LOCO_CHIMNEY_RADIUS := 0.14
const LOCO_CHIMNEY_HEIGHT := 0.4

# Shared mesh/material singletons. There can be dozens of wagons on later
# levels, so every wagon and the locomotive re-use the same handful of Mesh
# and Material resources - only each MeshInstance3D's transform differs.
static var _unit_box: BoxMesh
static var _unit_cylinder: CylinderMesh
static var _unit_sphere: SphereMesh
static var _materials: Dictionary = {}

var _game: Game
var _camera: Camera3D
var _wagons: Array[Node3D] = []
var _loco: Node3D


static func yaw_for(h: Vector2i) -> float:
	return atan2(float(-h.x), float(-h.y))


func setup(game: Game) -> void:
	_game = game
	_camera = Camera3D.new()
	_camera.fov = 70.0
	add_child(_camera)
	_camera.make_current()
	# minimal cab: dashboard box + window frame bars, children of the camera
	var dash := MeshInstance3D.new()
	var dash_mesh := BoxMesh.new()
	dash_mesh.size = Vector3(1.6, 0.5, 0.6)
	dash.mesh = dash_mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("772222")
	dash.material_override = mat
	dash.position = Vector3(0.0, -0.75, -0.9)
	_camera.add_child(dash)
	for side in [-1.0, 1.0]:
		var pillar := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.08, 1.6, 0.08)
		pillar.mesh = pm
		pillar.material_override = mat
		pillar.position = Vector3(side * 0.85, 0.0, -0.95)
		_camera.add_child(pillar)
	_loco = _build_loco()
	add_child(_loco)
	# The player sits INSIDE this locomotive, so its own bodywork must not be
	# drawn by the cab camera - the chimney rises to about eye height directly
	# ahead and blocked the view down the corridor. The cab pillars and
	# dashboard (children of the camera, above) already sell "you are in a
	# cab". The mesh stays in the scene on its own visual layer so any future
	# external/chase camera can still show the engine.
	_set_layer_recursive(_loco, LOCO_VISUAL_LAYER)
	_camera.set_cull_mask_value(LOCO_VISUAL_LAYER, false)


static func _box_mesh() -> BoxMesh:
	if _unit_box == null:
		_unit_box = BoxMesh.new()
		_unit_box.size = Vector3.ONE
	return _unit_box


static func _cylinder_mesh() -> CylinderMesh:
	if _unit_cylinder == null:
		_unit_cylinder = CylinderMesh.new()
		_unit_cylinder.top_radius = 0.5
		_unit_cylinder.bottom_radius = 0.5
		_unit_cylinder.height = 1.0
		_unit_cylinder.radial_segments = 12
	return _unit_cylinder


static func _sphere_mesh() -> SphereMesh:
	if _unit_sphere == null:
		_unit_sphere = SphereMesh.new()
		_unit_sphere.radius = 0.5
		_unit_sphere.height = 1.0
		_unit_sphere.radial_segments = 8
		_unit_sphere.rings = 4
	return _unit_sphere


# One StandardMaterial3D per (key, colour) pair, cached and reused - so e.g.
# every wagon body shares a single material instance.
static func _material(key: String, color: Color, unshaded: bool = false, alpha: float = 1.0) -> StandardMaterial3D:
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.7
		if unshaded:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if alpha < 1.0:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color.a = alpha
		_materials[key] = mat
	return _materials[key]


static func _add_box(parent: Node3D, box_size: Vector3, pos: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _box_mesh()
	mi.material_override = mat
	mi.scale = box_size
	mi.position = pos
	parent.add_child(mi)
	return mi


# A wheel: a cylinder scaled (in its own unrotated local space) to the right
# diameter/width, then rotated so its axle runs along local X - the flat
# face reads as a disc when the wagon is viewed from the side, as a wheel
# should.
static func _add_wheel(parent: Node3D, radius: float, width: float, pos: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _cylinder_mesh()
	mi.material_override = mat
	mi.scale = Vector3(radius * 2.0, width, radius * 2.0)
	mi.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	mi.position = pos
	parent.add_child(mi)
	return mi


# An open-top rail car: a coloured body sitting on grey wheels. Cargo (the
# item billboard) is attached on top by the caller, once its letter is known.
static func _build_wagon() -> Node3D:
	var wagon := Node3D.new()
	var body_mat := _material("wagon_body", Color("b5651d"))
	var wheel_mat := _material("wagon_wheel", Color("585858"))
	var body_y := WAGON_WHEEL_RADIUS * 1.1 + WAGON_BODY_SIZE.y / 2.0
	_add_box(wagon, WAGON_BODY_SIZE, Vector3(0.0, body_y, 0.0), body_mat)
	var wx := WAGON_BODY_SIZE.x / 2.0 + WAGON_WHEEL_WIDTH * 0.3
	var wz := WAGON_BODY_SIZE.z / 2.0 - WAGON_WHEEL_RADIUS * 0.8
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_add_wheel(wagon, WAGON_WHEEL_RADIUS, WAGON_WHEEL_WIDTH,
					Vector3(sx * wx, WAGON_WHEEL_RADIUS, sz * wz), wheel_mat)
	return wagon


# Height (above the wagon root, i.e. rail level) at which cargo should sit so
# it appears to ride in the open top of the car.
static func wagon_cargo_y() -> float:
	return WAGON_WHEEL_RADIUS * 1.1 + WAGON_BODY_SIZE.y + WAGON_CARGO_SIZE * 0.5


## Moves every visual under `node` onto `layer` alone, so a camera can exclude
## the whole assembly with one cull-mask bit.
static func _set_layer_recursive(node: Node, layer: int) -> void:
	if node is VisualInstance3D:
		node.set_layer_mask_value(1, false)
		node.set_layer_mask_value(layer, true)
	for c in node.get_children():
		_set_layer_recursive(c, layer)


static func _build_loco() -> Node3D:
	var loco := Node3D.new()
	var body_mat := _material("loco_body", Color("6fa8dc"))        # light blue upper body
	var chassis_mat := _material("loco_chassis", Color("1b2a4a"))  # dark navy chassis
	var wheel_mat := _material("loco_wheel", Color("c02020"))      # red wheels
	var rod_mat := _material("loco_rod", Color("d8b400"))          # yellow coupling rod
	var window_mat := _material("loco_window", Color("15181f"))
	var smoke_mat := _material("loco_smoke", Color(0.8, 0.8, 0.82), true, 0.5)

	var chassis_y := LOCO_WHEEL_RADIUS * 1.1
	_add_box(loco, LOCO_CHASSIS_SIZE, Vector3(0.0, chassis_y + LOCO_CHASSIS_SIZE.y / 2.0, 0.0), chassis_mat)
	var body_y := chassis_y + LOCO_CHASSIS_SIZE.y + LOCO_BODY_SIZE.y / 2.0
	_add_box(loco, LOCO_BODY_SIZE, Vector3(0.0, body_y, 0.0), body_mat)

	# Cab window toward the rear (forward is -Z, see yaw_for()).
	_add_box(loco, Vector3(0.5, 0.26, 0.05),
			Vector3(0.0, body_y + LOCO_BODY_SIZE.y * 0.15, LOCO_BODY_SIZE.z * 0.42), window_mat)

	# Chimney near the front, with a couple of grey smoke puffs above it.
	var chimney_pos := Vector3(0.0, body_y + LOCO_BODY_SIZE.y / 2.0 + LOCO_CHIMNEY_HEIGHT / 2.0,
			-LOCO_BODY_SIZE.z * 0.38)
	var chimney := MeshInstance3D.new()
	chimney.mesh = _cylinder_mesh()
	chimney.material_override = chassis_mat
	chimney.scale = Vector3(LOCO_CHIMNEY_RADIUS * 2.0, LOCO_CHIMNEY_HEIGHT, LOCO_CHIMNEY_RADIUS * 2.0)
	chimney.position = chimney_pos
	loco.add_child(chimney)
	for i in 2:
		var puff := MeshInstance3D.new()
		puff.mesh = _sphere_mesh()
		puff.material_override = smoke_mat
		var s := 0.16 + i * 0.08
		puff.scale = Vector3.ONE * s
		puff.position = chimney_pos + Vector3(0.0, LOCO_CHIMNEY_HEIGHT * 0.5 + s * 0.5 + i * 0.14, -i * 0.06)
		loco.add_child(puff)

	# Coupling rod, one strip along each side at wheel height.
	for sx in [-1.0, 1.0]:
		_add_box(loco, Vector3(LOCO_WHEEL_WIDTH * 0.6, 0.06, LOCO_BODY_SIZE.z * 0.7),
				Vector3(sx * (LOCO_CHASSIS_SIZE.x / 2.0 + 0.02), chassis_y, 0.0), rod_mat)

	# Three axles a side.
	var wx := LOCO_CHASSIS_SIZE.x / 2.0 + LOCO_WHEEL_WIDTH * 0.3
	var wz := LOCO_CHASSIS_SIZE.z * 0.32
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 0.0, 1.0]:
			_add_wheel(loco, LOCO_WHEEL_RADIUS, LOCO_WHEEL_WIDTH,
					Vector3(sx * wx, LOCO_WHEEL_RADIUS, sz * wz), wheel_mat)
	return loco


func _seg_pos(idx: int, alpha: float) -> Vector3:
	var cur: Array[Vector2i] = _game.sim.segments
	var prev: Array[Vector2i] = _game.prev_segments
	var cur_c: Vector2i = cur[idx]
	var prev_c: Vector2i = prev[idx] if idx < prev.size() else cur_c
	return WorldBuilder.cell_center(prev_c).lerp(WorldBuilder.cell_center(cur_c), alpha)


func _process(_delta: float) -> void:
	if _game == null or _game.sim.segments.is_empty():
		return
	var alpha := _game.tick_alpha
	var head := _seg_pos(0, alpha)
	var target_yaw := TrainView.yaw_for(_game.sim.heading)
	var prev_yaw := TrainView.yaw_for(_game.prev_heading)
	var yaw := lerp_angle(prev_yaw, target_yaw, smoothstep(0.0, 1.0, alpha))
	var lean := wrapf(target_yaw - prev_yaw, -PI, PI) * LEAN * sin(alpha * PI)
	_camera.position = head + Vector3(0.0, EYE_HEIGHT, 0.0)
	_camera.rotation = Vector3(0.0, yaw, lean)
	_loco.position = head
	_loco.rotation.y = yaw
	_sync_wagon_count()
	for i in _wagons.size():
		var w := _wagons[i]
		w.position = _seg_pos(i + 1, alpha)
		if i + 1 < _game.prev_segments.size():
			var d: Vector2i = _game.sim.segments[i] - _game.sim.segments[i + 1]
			if d != Vector2i.ZERO:
				w.rotation.y = TrainView.yaw_for(d)


func _sync_wagon_count() -> void:
	# On the completing tick the sim pushes the gate cell on as a new head
	# WITHOUT recording cargo for it (see TrainSim.tick()'s COMPLETE branch), so
	# segments briefly outnumber segment_items. Clamp to the cargo list, or the
	# loop below indexes one past its end - on every frame after every win.
	var wanted := mini(_game.sim.segments.size() - 1, _game.sim.segment_items.size())
	while _wagons.size() < wanted:
		var w := TrainView._build_wagon()
		var letter: String = _game.sim.segment_items[_wagons.size()]
		var cargo := WorldBuilder.make_item_sprite(letter, WAGON_CARGO_SIZE)
		cargo.position = Vector3(0.0, TrainView.wagon_cargo_y(), 0.0)
		w.add_child(cargo)
		add_child(w)
		_wagons.append(w)
	while _wagons.size() > wanted:
		_wagons.pop_back().queue_free()
