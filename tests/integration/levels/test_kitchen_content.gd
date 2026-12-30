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
const GAP_WIDTH: float = 0.8
const MAX_GAP_LENGTH: float = 2.4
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
	GameConfig.use_ingredient_size(GameConfig.balance.ingredient_size)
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
			if marker is LevelBlock:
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


func test_every_object_starts_where_somebody_can_take_it() -> void:
	var total: int = 0
	for item: ItemData in GameConfig.items.values():
		total += item.copies
	var places: ItemPlaces = ItemPlaces.new(_level)
	var ground: ItemGround = ItemGround.new(_level.get_world_3d())
	for random_seed: int in 20:
		var spots: Array[ItemSpot] = places.draw(random_seed)
		assert_int(spots.size()).is_equal(total)
		for spot: ItemSpot in spots:
			var place: Vector3 = spot.place.origin
			assert_bool(ground.can_be_reached(place)).override_failure_message(str(place)).is_true()


func test_only_the_ingredients_pass_through_the_gaps() -> void:
	var gaps: Array[Node3D] = _nodes(LevelGaps.TOPS)
	assert_array(gaps).is_not_empty()
	assert_int(_nodes(LevelGaps.FRAMES).size()).is_equal(gaps.size())
	var map: RID = _map_for(_chef, CollisionLayers.WORLD)
	var height: float = GameConfig.ingredient_size.gap_height
	var start: Vector3 = _nodes(&"spawn_chef")[0].global_position
	for gap: LevelBlock in gaps:
		var is_along_x: bool = gap.size.x > gap.size.z
		var through: Vector3 = Vector3.BACK if is_along_x else Vector3.RIGHT
		var length: float = minf(gap.size.x, gap.size.z)
		assert_float(gap.position.y).is_equal_approx(height, 0.001)
		assert_float(maxf(gap.size.x, gap.size.z)).is_equal_approx(GAP_WIDTH, 0.001)
		assert_float(length).is_less_equal(MAX_GAP_LENGTH)
		var middle: Vector3 = Vector3(gap.global_position.x, 0.0, gap.global_position.z)
		var hole: BoxShape3D = BoxShape3D.new()
		var side: float = GAP_WIDTH - TOLERANCE
		hole.size = (Vector3.ONE - through) * side + through * (length + 1.0)
		hole.size.y = height - TOLERANCE
		var centre: Vector3 = middle + Vector3.UP * height * 0.5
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
	assert_float(_chef.body_height_crouched).is_greater(height)


func _map_for(character: CharacterData, mask: int) -> RID:
	return _probe.create_map(character.body_radius, character.body_height_crouched, mask)


func _nodes(group: StringName) -> Array[Node3D]:
	var nodes: Array[Node3D] = []
	nodes.assign(get_tree().get_nodes_in_group(group))
	return nodes
