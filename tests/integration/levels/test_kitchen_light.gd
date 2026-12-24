class_name TestKitchenLight
extends GdUnitTestSuite
## The storage is the only dark zone of the kitchen (GDD §8.1).

const KITCHEN: PackedScene = preload("res://levels/kitchen/kitchen.tscn")
const DARK: StringName = &"storage"
## Distance between two checked points, and what has to be free around them.
const STEP: float = 1.0
const MARGIN: float = 0.2
## Of the range of a lamp: beyond it almost nothing arrives.
const BRIGHT: float = 0.8
## Only what comes in through its doors.
const LIT_SHARE: float = 0.1

var _level: Node3D
var _space: PhysicsDirectSpaceState3D
var _lamps: Array[Node]


func before() -> void:
	_level = auto_free(KITCHEN.instantiate())
	add_child(_level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_space = _level.get_world_3d().direct_space_state
	_lamps = _level.find_children("*", "OmniLight3D", true, false)


func test_every_other_zone_is_lit_in_all_its_corners() -> void:
	for zone: LevelZone in _level.find_children("*", "LevelZone", true, false):
		if zone.id != DARK:
			var points: Array[Vector3] = _free_points(zone)
			assert_int(points.size()).is_greater(0)
			var dark: Array = points.filter(func(point: Vector3) -> bool: return not _is_lit(point))
			assert_array(dark).override_failure_message("%s: %s" % [zone.id, dark]).is_empty()


func test_the_storage_is_dark_but_not_black() -> void:
	for zone: LevelZone in _level.find_children("*", "LevelZone", true, false):
		if zone.id == DARK:
			var points: Array[Vector3] = _free_points(zone)
			var lit: Array = points.filter(_is_lit)
			assert_int(points.size()).is_greater(0)
			assert_int(lit.size()).is_less(int(points.size() * LIT_SHARE))
	# With 0.07 the author did not need the flashlight. With 0.007 a player beside you is hardly seen.
	var world: WorldEnvironment = _level.get_node("Environment")
	assert_float(world.environment.ambient_light_energy).is_between(0.01, 0.02)


func _free_points(zone: LevelZone) -> Array[Vector3]:
	var ball: SphereShape3D = SphereShape3D.new()
	ball.radius = MARGIN
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.collision_mask = CollisionLayers.WORLD
	var points: Array[Vector3] = []
	for box: AABB in zone.boxes():
		for x: int in int(box.size.x / STEP):
			for z: int in int(box.size.z / STEP):
				var place: Vector3 = Vector3(x + 0.5, 0.0, z + 0.5) * STEP + box.position
				query.transform.origin = Vector3(place.x, 1.0, place.z)
				if _space.intersect_shape(query, 1).is_empty():
					points.append(query.transform.origin)
	return points


## A lamp without shadows goes through the walls.
func _is_lit(point: Vector3) -> bool:
	for lamp: OmniLight3D in _lamps:
		if point.distance_to(lamp.global_position) < lamp.omni_range * BRIGHT:
			var line: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				lamp.global_position, point, CollisionLayers.WORLD
			)
			if not lamp.shadow_enabled or _space.intersect_ray(line).is_empty():
				return true
	return false
