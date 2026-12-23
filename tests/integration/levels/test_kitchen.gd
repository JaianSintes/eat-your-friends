class_name TestKitchen
extends GdUnitTestSuite
## Requirements of the level (GDD §8.1).

const KITCHEN: PackedScene = preload("res://levels/kitchen/kitchen.tscn")
const ZONES: Array[StringName] = [
	&"main_kitchen", &"storage", &"cold_room", &"dining_room", &"staff_room", &"loading_bay"
]
const OUTSIDE: StringName = &"loading_bay"
const MIN_ACCESSES: int = 2
const MIN_DOOR: Vector2 = Vector2(1.2, 2.5)
const LONGEST_SIGHT: float = 20.0

var _level: Node3D
var _probe: LevelProbe
var _chef: CharacterData = GameConfig.characters[GameConfig.CHEF]
var _ingredient: CharacterData = GameConfig.characters[&"mushroom"]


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


func test_it_has_the_six_zones() -> void:
	var found: Array[StringName] = []
	for zone: LevelZone in _zones():
		found.append(zone.id)
		assert_int(zone.collision_layer).is_equal(CollisionLayers.TRIGGERS)
	assert_array(found).contains_exactly_in_any_order(ZONES)


func test_every_zone_has_two_accesses_for_the_chef() -> void:
	for zone: LevelZone in _zones():
		var widths: PackedFloat64Array = _probe.accesses(zone, MIN_DOOR.y, CollisionLayers.WORLD)
		assert_int(widths.size()).override_failure_message(zone.id).is_greater_equal(MIN_ACCESSES)
		for width: float in widths:
			assert_float(width).override_failure_message(zone.id).is_greater_equal(
				MIN_DOOR.x - LevelProbe.STEP
			)


## Crouched, the chef would still pass through a door that is too low.
func test_there_are_no_low_doors() -> void:
	for zone: LevelZone in _zones():
		var doors: PackedFloat64Array = _probe.accesses(zone, MIN_DOOR.y, CollisionLayers.WORLD)
		var openings: PackedFloat64Array = _probe.accesses(
			zone, _chef.body_height_crouched, CollisionLayers.WORLD
		)
		assert_array(openings).override_failure_message(zone.id).is_equal(doors)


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


## Only the walls count: a way over the furniture could be shorter than one around it.
func test_the_chef_appears_far_from_the_ingredients() -> void:
	var map: RID = _probe.create_map(
		_ingredient.body_radius, _ingredient.body_height_crouched, CollisionLayers.WORLD_WALLS
	)
	var chefs: Array[Vector3] = _places(&"spawn_chef")
	assert_array(chefs).is_not_empty()
	for chef: Vector3 in chefs:
		for ingredient: Vector3 in _places(&"spawn_ingredient"):
			var way: float = _probe.distance(map, chef, ingredient)
			assert_float(way).is_between(GameConfig.balance.chef_spawn_min_path_distance, 1000.0)


## One for each player: until the roles exist, everybody is an ingredient.
func test_the_ingredients_appear_together_without_overlapping() -> void:
	var places: Array[Vector3] = _places(&"spawn_ingredient")
	assert_int(places.size()).is_greater_equal(SessionRoster.MAX_PLAYERS)
	var body: CapsuleShape3D = CapsuleShape3D.new()
	body.radius = _ingredient.body_radius
	body.height = _ingredient.body_height
	for index: int in places.size():
		assert_str(_zone_at(places[index])).is_equal("dining_room")
		var centre: Vector3 = places[index] + Vector3.UP * (body.height * 0.5 + 0.05)
		assert_bool(_probe.is_free(body, centre, CollisionLayers.WORLD)).is_true()
		for other: int in index:
			var separation: float = places[index].distance_to(places[other])
			assert_float(separation).is_greater(_ingredient.body_radius * 2.0)


func test_no_line_of_sight_inside_is_too_long() -> void:
	const DIRECTIONS: int = 120
	var inside: AABB = _inside()
	var head: SphereShape3D = SphereShape3D.new()
	head.radius = 0.2
	var longest: float = 0.0
	var worst: String = ""
	for x: int in int(inside.size.x):
		for z: int in int(inside.size.z):
			var eye: Vector3 = Vector3(x + 0.5, _chef.camera_height, z + 0.5)
			# From the inside of a wall nothing stops the ray.
			if not _probe.is_free(head, eye, CollisionLayers.WORLD):
				continue
			for index: int in DIRECTIONS:
				var direction: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, PI * index / DIRECTIONS)
				var length: float = _sight(eye, direction, inside) + _sight(eye, -direction, inside)
				if length > longest:
					longest = length
					worst = "%.1f m through %s, direction %s" % [length, eye, direction]
	assert_float(longest).override_failure_message(worst).is_between(1.0, LONGEST_SIGHT)


func test_floors_walls_and_ceilings_are_walls() -> void:
	for body: Node in _level.find_children("*", "StaticBody3D", true, false):
		if str(body.name).begins_with("Wall") or str(body.name).begins_with("Floor"):
			(
				assert_int((body as StaticBody3D).collision_layer)
				. override_failure_message(body.name)
				. is_equal(CollisionLayers.WORLD_WALLS)
			)
	for zone: LevelZone in _zones():
		for box: AABB in zone.boxes():
			var middle: Vector3 = box.get_center()
			var walls: int = CollisionLayers.WORLD_WALLS
			var down: float = _probe.free_length(middle, Vector3.DOWN, LevelProbe.FAR, walls)
			var up: float = _probe.free_length(middle, Vector3.UP, LevelProbe.FAR, walls)
			assert_float(down).override_failure_message(zone.id).is_less(box.size.y)
			assert_bool(up < box.size.y).override_failure_message(zone.id).is_equal(
				zone.id != OUTSIDE
			)


## Up to the way out: outside there is no limit.
func _sight(eye: Vector3, direction: Vector3, inside: AABB) -> float:
	var length: float = _probe.free_length(eye, direction, LevelProbe.FAR, CollisionLayers.WORLD)
	var end: Vector3 = eye + direction * length
	if inside.has_point(end):
		return length
	var way_out: Variant = inside.intersects_segment(end, eye)
	if way_out == null:
		return length
	var place: Vector3 = way_out
	return eye.distance_to(place)


func _inside() -> AABB:
	var found: AABB = AABB()
	for zone: LevelZone in _zones():
		if zone.id != OUTSIDE:
			for box: AABB in zone.boxes():
				found = box if found.size == Vector3.ZERO else found.merge(box)
	return found


func _zones() -> Array[LevelZone]:
	var zones: Array[LevelZone] = []
	zones.assign(get_tree().get_nodes_in_group(LevelZone.GROUP))
	return zones


func _zone_at(place: Vector3) -> StringName:
	for zone: LevelZone in _zones():
		if zone.has_point(place):
			return zone.id
	return &""


func _places(group: StringName) -> Array[Vector3]:
	var places: Array[Vector3] = []
	for marker: Node3D in get_tree().get_nodes_in_group(group):
		places.append(marker.global_position)
	return places
