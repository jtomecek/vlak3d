extends TestCase


func _fwd(h: Vector2i) -> Vector3:
	return Vector3(0, 0, -1).rotated(Vector3.UP, TrainView.yaw_for(h))


func test_yaw_maps_headings_to_world_forward() -> void:
	assert_true(_fwd(Vector2i.RIGHT).distance_to(Vector3(1, 0, 0)) < 0.001, "RIGHT")
	assert_true(_fwd(Vector2i.LEFT).distance_to(Vector3(-1, 0, 0)) < 0.001, "LEFT")
	assert_true(_fwd(Vector2i.DOWN).distance_to(Vector3(0, 0, 1)) < 0.001, "DOWN")
	assert_true(_fwd(Vector2i.UP).distance_to(Vector3(0, 0, -1)) < 0.001, "UP")
