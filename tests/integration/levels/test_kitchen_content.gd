class_name TestKitchenContent
extends GdUnitTestSuite
## Furniture, gaps, ramps and markers of the level (GDD §8.1, TECH_SPEC §5.4).

const KITCHEN: PackedScene = preload("res://levels/kitchen/kitchen.tscn")
const MINIMUMS: Dictionary[StringName, int] = {
	&"station_post": 4,
	&"task_fuse_item": 4,
	&"task_fuse_panel": 2,
	&"task_grate": 3,
	&"task_lift_lever": 2,
	&"task_lift": 1,
	&"task_switch": 4,
	&"exit_door": 1,
}
const MIN_SWITCH_ROOMS: int = 3
const GAP_SIDE: float = 0.8
const MAX_GAP_LENGTH: float = 2.4
const MIN_EXIT_WIDTH: float = 4.0
const MAX_STANDING_HEIGHT: float = 2.2
## What goes through a gap has to be a bit smaller than it.
const TOLERANCE: float = 0.02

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


func test_every_group_has_its_minimum() -> void:
	for group: StringName in MINIMUMS:
		var count: int = get_tree().get_nodes_in_group(group).size()
		assert_int(count).override_failure_message(group).is_greater_equal(MINIMUMS[group])


func test_everybody_can_reach_every_marker() -> void:
	var small: RID = _map_for(_ingredient, CollisionLayers.WORLD)
	var big: RID = _map_for(_chef, CollisionLayers.WORLD)
	var start: Vector3 = _nodes(&"spawn_ingredient")[0].global_position
	for group: StringName in MINIMUMS:
		for marker: Node3D in _nodes(group):
			var place: Vector3 = marker.global_position
			if marker is GreyBlock:
				# The door is closed: in front of it is enough.
				place += Vector3.RIGHT
			(
				assert_float(_probe.distance(small, start, place))
				. override_failure_message(marker.name)
				. is_less(INF)
			)
			(
				assert_float(_probe.distance(big, start, place))
				. override_failure_message(marker.name)
				. is_less(INF)
			)


## The way of the test before can end up to 1 m away: this one looks at the marker itself.
func test_the_markers_are_on_a_free_piece_of_floor() -> void:
	const RADIUS: float = 0.2
	var ball: SphereShape3D = SphereShape3D.new()
	ball.radius = RADIUS
	var groups: Array[StringName] = MINIMUMS.keys()
	groups.append_array([&"spawn_ingredient", &"spawn_chef"] as Array[StringName])
	groups.erase(&"exit_door")
	for group: StringName in groups:
		for marker: Node3D in _nodes(group):
			var centre: Vector3 = marker.global_position + Vector3.UP * (RADIUS + TOLERANCE)
			(
				assert_bool(_probe.is_free(ball, centre, CollisionLayers.WORLD))
				. override_failure_message(marker.name)
				. is_true()
			)
			var height: float = _probe.free_length(centre, Vector3.DOWN, 1.0, CollisionLayers.WORLD)
			assert_float(height).override_failure_message(marker.name).is_equal_approx(
				RADIUS + TOLERANCE, TOLERANCE
			)


## The feet of the ingredient are on top of its counter, and the chef places it from the marker.
func test_each_ingredient_has_its_post() -> void:
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	var posts: Array[StationPost] = StationPost.find_all(get_tree())
	var seats: Array[Vector3] = []
	var ingredients: Array[StringName] = []
	for post: StationPost in posts:
		seats.append(post.seat_place())
		ingredients.append(post.ingredient)
	var expected: Array[StringName] = GameConfig.CHARACTERS.slice(1)
	assert_array(ingredients).is_equal(expected)
	var body: CapsuleShape3D = CapsuleShape3D.new()
	body.radius = GameConfig.characters[GameConfig.INGREDIENT].body_radius
	body.height = GameConfig.characters[GameConfig.INGREDIENT].body_height
	for index: int in posts.size():
		var centre: Vector3 = seats[index] + Vector3.UP * (body.height * 0.5 + 0.01)
		assert_bool(_probe.is_free(body, centre, CollisionLayers.WORLD)).is_true()
		var line: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			centre, seats[index] + Vector3.DOWN * 0.05, CollisionLayers.WORLD_PROPS
		)
		assert_dict(space.intersect_ray(line)).is_not_empty()
		var place: Vector3 = posts[index].global_position
		var way: Vector3 = seats[index] - place
		var chosen: int = GrabRules.find_most_centred(
			_level.get_world_3d(), place, atan2(-way.x, -way.z), seats
		)
		assert_int(chosen).is_equal(index)
		# From the same place, whoever rescues can point at the ingredient and at the counter.
		var eye: Vector3 = place + Vector3.UP * GameConfig.characters[&"carrot"].camera_height
		for target: Vector3 in [centre, seats[index] + Vector3.DOWN * 0.3]:
			var view: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				eye, target, CollisionLayers.WORLD | CollisionLayers.INTERACTABLES
			)
			view.collide_with_areas = true
			assert_object(space.intersect_ray(view)["collider"]).is_same(posts[index].rescue)


## Only the walls count, as with the place where the chef appears.
func test_the_switches_are_far_from_each_other() -> void:
	var map: RID = _map_for(_ingredient, CollisionLayers.WORLD_WALLS)
	var switches: Array[Node3D] = _nodes(&"task_switch")
	var rooms: Dictionary[StringName, bool] = {}
	for index: int in switches.size():
		rooms[_zone_at(switches[index].global_position)] = true
		for other: int in index:
			var way: float = _probe.distance(
				map, switches[index].global_position, switches[other].global_position
			)
			assert_float(way).is_between(GameConfig.balance.twin_switch_min_path_distance, 1000.0)
	assert_int(rooms.size()).is_greater_equal(MIN_SWITCH_ROOMS)


func test_only_the_ingredients_pass_through_the_gaps() -> void:
	var gaps: Array[Node3D] = _nodes(&"ingredient_gap")
	assert_array(gaps).is_not_empty()
	var map: RID = _map_for(_chef, CollisionLayers.WORLD)
	var start: Vector3 = _nodes(&"spawn_chef")[0].global_position
	for gap: GreyBlock in gaps:
		var is_along_x: bool = gap.size.x > gap.size.z
		var through: Vector3 = Vector3.BACK if is_along_x else Vector3.RIGHT
		var length: float = minf(gap.size.x, gap.size.z)
		assert_float(gap.position.y).is_equal_approx(GAP_SIDE, 0.001)
		assert_float(maxf(gap.size.x, gap.size.z)).is_equal_approx(GAP_SIDE, 0.001)
		assert_float(length).is_less_equal(MAX_GAP_LENGTH)
		var middle: Vector3 = Vector3(gap.global_position.x, 0.0, gap.global_position.z)
		var hole: BoxShape3D = BoxShape3D.new()
		var side: float = GAP_SIDE - TOLERANCE
		hole.size = (Vector3.ONE - through) * side + through * (length + 1.0)
		var centre: Vector3 = middle + Vector3.UP * GAP_SIDE * 0.5
		(
			assert_bool(_probe.is_free(hole, centre, CollisionLayers.WORLD))
			. override_failure_message(gap.name)
			. is_true()
		)
		for end: Vector3 in [middle + through, middle - through]:
			(
				assert_float(_probe.distance(map, start, end))
				. override_failure_message(gap.name)
				. is_less(INF)
			)
	assert_float(_chef.body_height_crouched).is_greater(GAP_SIDE)
	assert_float(_ingredient.body_height_crouched).is_less(GAP_SIDE)


## Each one is seen from the two zones that it joins.
func test_there_are_no_other_low_openings() -> void:
	var low: int = 0
	for zone: LevelZone in _zones():
		low += _probe.accesses(zone, GAP_SIDE - TOLERANCE, CollisionLayers.WORLD_WALLS).size()
		low -= _probe.accesses(zone, _chef.body_height, CollisionLayers.WORLD_WALLS).size()
	assert_int(low).is_equal(_nodes(&"ingredient_gap").size() * 2)


## Above that height the chef could not grab anybody.
func test_nobody_can_stand_too_high() -> void:
	var body: CapsuleShape3D = CapsuleShape3D.new()
	body.radius = _ingredient.body_radius
	body.height = _ingredient.body_height_crouched
	for block: GreyBlock in _blocks():
		var top: float = block.global_position.y + block.size.y * block.global_basis.y.y
		if top > MAX_STANDING_HEIGHT + _ingredient.jump_height + TOLERANCE:
			continue
		var on_top: Vector3 = Vector3(block.global_position.x, top, block.global_position.z)
		var centre: Vector3 = on_top + Vector3.UP * (body.height * 0.5 + TOLERANCE)
		if _probe.is_free(body, centre, CollisionLayers.WORLD_WALLS):
			assert_float(top).override_failure_message(block.name).is_less_equal(
				MAX_STANDING_HEIGHT + TOLERANCE
			)


func test_counters_and_boxes_are_climbed_with_one_jump() -> void:
	var counters: Array[Node3D] = _nodes(&"counter")
	assert_array(counters).is_not_empty()
	for counter: GreyBlock in counters:
		assert_float(counter.size.y).override_failure_message(counter.name).is_between(
			0.9 - TOLERANCE, 1.2 + TOLERANCE
		)
		assert_float(counter.size.y).is_less(_ingredient.jump_height)


func test_there_are_ramps_and_they_lead_somewhere() -> void:
	var ramps: Array[Node3D] = _nodes(&"ramp")
	assert_int(ramps.size()).is_greater_equal(2)
	var map: RID = _map_for(_ingredient, CollisionLayers.WORLD)
	var start: Vector3 = _nodes(&"spawn_ingredient")[0].global_position
	for ramp: GreyBlock in ramps:
		var slope: float = rad_to_deg(ramp.global_basis.y.angle_to(Vector3.UP))
		assert_float(slope).override_failure_message(ramp.name).is_between(5.0, 15.0)
		var along: Vector3 = ramp.global_basis.x * signf(ramp.global_basis.x.y)
		var middle: Vector3 = ramp.global_position + ramp.global_basis.y * ramp.size.y
		var top: Vector3 = middle + along * (ramp.size.x * 0.5)
		var beyond: Vector3 = top + Vector3(along.x, 0.0, along.z).normalized()
		(
			assert_float(_probe.distance(map, start, beyond))
			. override_failure_message(ramp.name)
			. is_less(INF)
		)
		var floor_below: float = _probe.free_length(
			beyond + Vector3.UP * 0.5, Vector3.DOWN, 2.0, CollisionLayers.WORLD_WALLS
		)
		assert_float(floor_below).override_failure_message(ramp.name).is_equal_approx(0.5, 0.05)


func test_the_exit_is_wide() -> void:
	for door: GreyBlock in _nodes(&"exit_door"):
		assert_float(maxf(door.size.x, door.size.z)).is_greater_equal(MIN_EXIT_WIDTH)
		assert_str(_zone_at(door.global_position + Vector3.RIGHT)).is_equal("loading_bay")


func test_every_zone_has_objects_that_look_like_the_disguises() -> void:
	var zones: Dictionary[StringName, bool] = {}
	for thing: Node3D in _nodes(&"disguise_lookalike"):
		zones[_zone_at(thing.global_position)] = true
	assert_int(zones.size()).is_equal(_zones().size())
	assert_bool(zones.has(&"")).is_false()


## Walls also stop the grab, the smell and the voice (TECH_SPEC §10). What is floor counts as
## one: the stage, the dock and the ramps.
func test_only_the_furniture_is_not_a_wall() -> void:
	const WALLS: Array[String] = [
		"Wall", "Floor", "Ceiling", "Partition", "Door", "Gap", "Stage", "Dock", "Ramp", "ExitDoor"
	]
	for block: GreyBlock in _blocks():
		var is_wall: bool = WALLS.any(
			func(prefix: String) -> bool: return str(block.name).begins_with(prefix)
		)
		assert_int(block.collision_layer).override_failure_message(block.name).is_equal(
			CollisionLayers.WORLD_WALLS if is_wall else CollisionLayers.WORLD_PROPS
		)


func _map_for(character: CharacterData, mask: int) -> RID:
	return _probe.create_map(character.body_radius, character.body_height_crouched, mask)


func _nodes(group: StringName) -> Array[Node3D]:
	var nodes: Array[Node3D] = []
	nodes.assign(get_tree().get_nodes_in_group(group))
	return nodes


func _zones() -> Array[LevelZone]:
	var zones: Array[LevelZone] = []
	zones.assign(get_tree().get_nodes_in_group(LevelZone.GROUP))
	return zones


func _blocks() -> Array[GreyBlock]:
	var blocks: Array[GreyBlock] = []
	blocks.assign(_level.find_children("*", "StaticBody3D", true, false))
	return blocks


func _zone_at(place: Vector3) -> StringName:
	for zone: LevelZone in _zones():
		if zone.has_point(place):
			return zone.id
	return &""
