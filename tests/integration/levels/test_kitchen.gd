class_name TestKitchen
extends GdUnitTestSuite
## Requirements of the level (GDD §8.1).

const KITCHEN: PackedScene = preload("res://levels/kitchen/kitchen.tscn")
var _level: Node3D
var _probe: LevelProbe
var _chef: CharacterData = GameConfig.characters[GameConfig.CHEF]


## Nobody changes the level, so one is enough for all the tests.
func before() -> void:
	_level = KITCHEN.instantiate()
	add_child(_level)
	# The physics server knows the shapes from the next step.
	await get_tree().physics_frame
	await get_tree().physics_frame
	_probe = LevelProbe.new(_level)


func after() -> void:
	_probe.free_maps()
	_level.free()


func test_the_chef_can_go_from_any_zone_to_any_other() -> void:
	var map: RID = _probe.create_map(_chef.body_radius, _chef.body_height, CollisionLayers.WORLD)
	var start: Vector3 = _places(&"spawn_chef")[0]
	for zone: LevelZone in _zones():
		for box: AABB in zone.boxes():
			var corner: Vector3 = box.position + Vector3(1.0, 0.0, 1.0)
			(
				assert_float(_probe.distance(map, start, corner))
				. override_failure_message(zone.id)
				. is_less(INF)
			)


func _zones() -> Array[LevelZone]:
	var zones: Array[LevelZone] = []
	zones.assign(get_tree().get_nodes_in_group(LevelZone.GROUP))
	return zones


func _places(group: StringName) -> Array[Vector3]:
	var places: Array[Vector3] = []
	for marker: Node3D in get_tree().get_nodes_in_group(group):
		places.append(marker.global_position)
	return places
