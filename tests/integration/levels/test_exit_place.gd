class_name TestExitPlace
extends GdUnitTestSuite
## The exit in the real kitchen (GDD §7.3).

const KITCHEN: PackedScene = preload("res://levels/kitchen/kitchen.tscn")
const MIN_WIDTH: float = 4.0

var _level: Node3D
var _probe: LevelProbe
var _door: LevelBlock


func before() -> void:
	_level = KITCHEN.instantiate()
	add_child(_level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_probe = LevelProbe.new(_level)
	_door = get_tree().get_first_node_in_group(&"exit_door")


func after() -> void:
	_probe.free_maps()
	_level.free()


func test_it_is_wide_and_in_the_loading_bay() -> void:
	assert_float(maxf(_door.size.x, _door.size.z)).is_greater_equal(MIN_WIDTH)
	var inside: Vector3 = _door.global_position + Vector3.RIGHT
	var zones: Array[StringName] = []
	for zone: LevelZone in get_tree().get_nodes_in_group(&"zone"):
		if zone.has_point(inside):
			zones.append(zone.id)
	assert_array(zones).is_equal([&"loading_bay"])


## Whoever escapes goes on running until the answer of the host arrives.
func test_behind_the_exit_there_is_a_closed_piece_of_floor() -> void:
	var door: Vector3 = _door.global_position
	for z: float in [-2.0, 0.0, 2.0] as Array[float]:
		for x: float in [0.5, 2.0, 3.8] as Array[float]:
			var place: Vector3 = door + Vector3(-x, 0.5, z)
			var height: float = _probe.free_length(
				place, Vector3.DOWN, 2.0, CollisionLayers.WORLD_WALLS
			)
			assert_float(height).is_equal_approx(0.5, 0.02)
	for direction: Vector3 in [Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		var wall: float = _probe.free_length(
			door + Vector3(-2.0, 1.0, 0.0), direction, 10.0, CollisionLayers.WORLD_WALLS
		)
		assert_float(wall).is_less(3.0)
