class_name TestOcclusion
extends GdUnitTestSuite
## What is a wall for a sound (TECH_SPEC §8.2), and what is not.

const DOOR: PackedScene = preload("res://gameplay/exit/exit_door.tscn")
const HERE: Vector3 = Vector3(0.0, 1.6, 2.0)
const THERE: Vector3 = Vector3(0.0, 1.6, -2.0)


func test_only_the_walls_count() -> void:
	const LAYERS: Dictionary[int, bool] = {
		CollisionLayers.WORLD_WALLS: true,
		CollisionLayers.WORLD_PROPS: false,
		CollisionLayers.INGREDIENTS: false,
		CollisionLayers.CHEF: false,
	}
	var body: StaticBody3D = _add_wall(0.0)
	for layer: int in LAYERS:
		body.collision_layer = layer
		await _wait()
		assert_bool(_is_behind()).is_equal(LAYERS[layer])


## Its shutter does not go up to the top: the line still meets it.
func test_an_open_door_does_not_count_and_a_wall_after_it_does() -> void:
	var door: ExitDoor = auto_free(DOOR.instantiate())
	door.rotation.y = PI * 0.5
	add_child(door)
	await _wait()
	assert_bool(_is_behind()).is_true()
	door.open()
	await _wait()
	assert_bool(_is_behind()).is_false()
	var wall: StaticBody3D = _add_wall(-1.0)
	await _wait()
	assert_bool(_is_behind()).is_true()
	wall.collision_layer = 0
	door.close()
	await _wait()
	assert_bool(_is_behind()).is_true()


func _is_behind() -> bool:
	return Occlusion.is_behind_a_wall(get_tree().root.world_3d, HERE, THERE)


func _add_wall(z: float) -> StaticBody3D:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(4.0, 4.0, 0.2)
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	var wall: StaticBody3D = auto_free(StaticBody3D.new())
	wall.add_child(collision)
	wall.position = Vector3(0.0, 1.0, z)
	add_child(wall)
	return wall


func _wait() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
