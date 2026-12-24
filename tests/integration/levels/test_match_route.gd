class_name TestMatchRoute
extends GdUnitTestSuite
## The routes of tools/instances.py --match and --abilities are not blocked for anybody, and each
## key is pressed where it reaches. The captures and the abilities themselves are not here: nobody
## else plays.

const KITCHEN: PackedScene = preload("res://levels/kitchen/kitchen.tscn")
const INGREDIENT: PackedScene = preload("res://entities/player_base/player_base.tscn")
const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")
const ID: int = 1
const HURRY: int = 32
## Seconds between two keys, at most.
const LONGEST: float = 30.0

var _level: Node3D
var _movement: MovementLink


func before() -> void:
	Engine.time_scale = HURRY
	Engine.physics_ticks_per_second *= HURRY


func after() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second /= HURRY


func before_test() -> void:
	_level = auto_free(KITCHEN.instantiate())
	add_child(_level)
	_movement = auto_free(MovementLink.new())
	add_child(_movement)


func test_everybody_reaches_its_places() -> void:
	for character: StringName in GameConfig.CHARACTERS:
		await _check_route(character, MatchRoute.new())


func test_everybody_reaches_its_places_with_the_abilities() -> void:
	for character: StringName in GameConfig.CHARACTERS:
		await _check_route(character, AbilityRoute.new())


## In one match, each beat is made by somebody, and nobody waits for one that comes before.
func test_every_ability_has_its_beat() -> void:
	var uses: Array[int] = []
	for character: StringName in GameConfig.CHARACTERS:
		var last: int = 0
		for step: MatchStep in AbilityRoute.ability_steps_of(character):
			if step.action == MatchStep.Action.USE:
				uses.append(step.until)
			if step.action != MatchStep.Action.WALK:
				assert_int(step.until).is_greater(last)
				last = step.until
	uses.sort()
	assert_array(uses).is_equal([1, 2, 3, 4, 7])


## If not, it would take the place where it was used as the one where it has to be.
func test_it_waits_until_its_roll_ends() -> void:
	var route: AbilityRoute = AbilityRoute.new()
	var player: PlayerBase = _add(&"potato", route)
	assert_vector(route.read(0.0).direction).is_not_equal(Vector2.ZERO)
	EventBus.ability_activated.emit(ID, &"roll")
	assert_vector(route.read(0.0).direction).is_equal(Vector2.ZERO)
	EventBus.ability_ended.emit(ID, &"roll")
	assert_vector(route.read(0.0).direction).is_not_equal(Vector2.ZERO)
	player.free()


func _check_route(character: StringName, route: MatchRoute) -> void:
	var player: PlayerBase = _add(character, route)
	var waited: float = 0.0
	while not route.is_finished() and waited < LONGEST:
		await get_tree().physics_frame
		waited += get_physics_process_delta_time()
		var step: MatchStep = route.current()
		if step == null or step.action == MatchStep.Action.WALK:
			continue
		await _check_reach(player, step)
		route.beat = step.until
		waited = 0.0
	(
		assert_bool(route.is_finished())
		. override_failure_message("%s stopped at %s" % [character, player.global_position])
		. is_true()
	)
	player.free()


func _add(character: StringName, route: MatchRoute) -> PlayerBase:
	var is_chef: bool = character == GameConfig.CHEF
	var player: PlayerBase = (CHEF if is_chef else INGREDIENT).instantiate()
	player.data = GameConfig.characters[character]
	player.add_child(route)
	_level.add_child(player)
	var places: SpawnPoints = SpawnPoints.new(get_tree())
	player.teleport(places.next_for(character).global_position)
	player.start(ID, _movement, route)
	return player


func _check_reach(player: PlayerBase, step: MatchStep) -> void:
	# The view turns in the next step.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if step.action == MatchStep.Action.GRAB:
		var problem: StringName = GrabRules.find_reach_problem(
			player.get_world_3d(), player.global_position, player.input.yaw, step.place
		)
		assert_str(problem).override_failure_message("%s: %s" % [step.place, problem]).is_empty()
	elif step.action == MatchStep.Action.RESCUE:
		assert_str(player.interactor.target.id).is_equal("rescue_potato")
