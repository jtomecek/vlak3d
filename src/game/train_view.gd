class_name TrainView
extends Node3D

const EYE_HEIGHT := 1.5
const LEAN := 0.05

var _game: Game
var _camera: Camera3D
var _wagons: Array[MeshInstance3D] = []
var _loco: MeshInstance3D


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
	_loco = _make_body(Color("cc2222"))
	add_child(_loco)


func _make_body(color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(1.2, 1.0, 1.8)
	mi.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mi.material_override = mat
	return mi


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
	_loco.position = head + Vector3(0.0, 0.5, 0.0)
	_loco.rotation.y = yaw
	_sync_wagon_count()
	for i in _wagons.size():
		var w := _wagons[i]
		w.position = _seg_pos(i + 1, alpha) + Vector3(0.0, 0.5, 0.0)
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
		var w := _make_body(Color("2255cc"))
		var letter: String = _game.sim.segment_items[_wagons.size()]
		var style: Array = WorldBuilder.ITEM_STYLES[letter]
		var cargo := MeshInstance3D.new()
		cargo.mesh = WorldBuilder.mesh_for(style[0])
		var mat := StandardMaterial3D.new()
		mat.albedo_color = style[1]
		cargo.material_override = mat
		cargo.scale = Vector3.ONE * 0.45
		cargo.position = Vector3(0.0, 0.8, 0.0)
		w.add_child(cargo)
		add_child(w)
		_wagons.append(w)
	while _wagons.size() > wanted:
		_wagons.pop_back().queue_free()
