class_name TestLiftPlace
extends GdUnitTestSuite
## The freight lift in the real kitchen: its hatch closes the only way in, and it is not a place
## to hide from the chef for ever (GDD §7.2).

const KITCHEN: PackedScene = preload("res://levels/kitchen/kitchen.tscn")
const SKIN: float = 0.02

var _level: Node3D
var _lift: FreightLift
var _probe: LevelProbe
var _chef: CharacterData = GameConfig.characters[GameConfig.CHEF]
var _ingredient: CharacterData = GameConfig.characters[GameConfig.INGREDIENT]


func before() -> void:
	_level = KITCHEN.instantiate()
	add_child(_level)
	var marker: Marker3D = get_tree().get_first_node_in_group(TaskDraw.LIFT)
	_lift = TaskLink.SCENES[TaskDraw.LIFT].instantiate()
	_level.add_child(_lift)
	_lift.global_transform = marker.global_transform
	await get_tree().physics_frame
	await get_tree().physics_frame
	_probe = LevelProbe.new(_level)


func after() -> void:
	_probe.free_maps()
	_level.free()


## With the bars closed, the hands of the chef get to every corner.
func test_the_chef_reaches_everybody_inside() -> void:
	assert_bool(_lift.is_open).is_false()
	var outside: float = FreightLift.THRESHOLD + 0.1 + _chef.body_radius + SKIN
	for x: float in [-0.49, 0.0, 0.49] as Array[float]:
		for z: float in [-0.14, 0.6] as Array[float]:
			var feet: Vector3 = _lift.to_global(Vector3(x, 0.0, z))
			assert_bool(_fits(_ingredient, feet)).is_true()
			var from: Vector3 = _lift.to_global(Vector3(clampf(x, -0.3, 0.3), 0.0, outside))
			assert_bool(_fits(_chef, from)).is_true()
			var centre: Vector3 = feet + Vector3.UP * _ingredient.body_height * 0.5
			var way: Vector3 = centre - from
			var problem: StringName = GrabRules.find_reach_problem(
				_level.get_world_3d(), from, atan2(-way.x, -way.z), centre
			)
			assert_str(problem).override_failure_message("%s: %s" % [feet, problem]).is_empty()


func test_the_hatch_closes_the_whole_way() -> void:
	for x: float in [-0.49, -0.25, 0.0, 0.25, 0.49] as Array[float]:
		var line: Vector3 = _lift.to_global(Vector3(x, 0.0, FreightLift.THRESHOLD + 0.05))
		assert_bool(_fits(_ingredient, line)).is_false()
	# The sides, the back and the top are walls.
	var inside: Vector3 = _lift.to_global(Vector3(0.0, 1.0, 0.3))
	for direction: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.UP]:
		var free: float = _probe.free_length(inside, direction, 5.0, CollisionLayers.WORLD_WALLS)
		assert_float(free).is_less(1.6)


func test_open_everybody_can_go_in() -> void:
	var hatch: StaticBody3D = _lift.get_node("Hatch")
	hatch.collision_layer = 0
	for data: CharacterData in [_ingredient, _chef] as Array[CharacterData]:
		var line: Vector3 = _lift.to_global(Vector3(0.0, 0.0, FreightLift.THRESHOLD + 0.05))
		assert_bool(_fits(data, line)).is_true()
	hatch.collision_layer = CollisionLayers.WORLD_PROPS


## Alone, nobody holds the lever and works inside at the same time.
func test_the_levers_are_far_from_it() -> void:
	for lever: Marker3D in get_tree().get_nodes_in_group(TaskDraw.LIFT_LEVER):
		var way: float = lever.global_position.distance_to(_lift.global_position)
		assert_float(way).is_greater(GameConfig.balance.interact_ray_length * 3.0)


func _fits(data: CharacterData, feet: Vector3) -> bool:
	var body: CapsuleShape3D = CapsuleShape3D.new()
	body.radius = data.body_radius
	body.height = data.body_height - SKIN
	return _probe.is_free(
		body, feet + Vector3.UP * (data.body_height * 0.5 + SKIN), CollisionLayers.WORLD
	)
