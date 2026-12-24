class_name TestMatchRoute
extends GdUnitTestSuite
## The route of tools/instances.py --match is not blocked for anybody, and each key is pressed
## where it reaches. The captures themselves are not here: nobody else plays.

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
		await _check_route(character)


func _check_route(character: StringName) -> void:
	var player: PlayerBase = _add(character)
	var route: MatchRoute = player.input
	var waited: float = 0.0
	while not route.is_finished() and waited < LONGEST:
		await get_tree().physics_frame
		waited += get_physics_process_delta_time()
		var step: MatchRoute.Step = route.current()
		if step == null or step.action == MatchRoute.Action.WALK:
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


func _add(character: StringName) -> PlayerBase:
	var is_chef: bool = character == GameConfig.CHEF
	var player: PlayerBase = (CHEF if is_chef else INGREDIENT).instantiate()
	player.data = GameConfig.characters[character]
	var route: MatchRoute = MatchRoute.new()
	player.add_child(route)
	_level.add_child(player)
	var places: SpawnPoints = SpawnPoints.new(get_tree())
	player.teleport(places.next_for(character).global_position)
	player.start(ID, _movement, route)
	return player


func _check_reach(player: PlayerBase, step: MatchRoute.Step) -> void:
	# The view turns in the next step.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if step.action == MatchRoute.Action.GRAB:
		var problem: StringName = GrabRules.find_reach_problem(
			player.get_world_3d(), player.global_position, player.input.yaw, step.place
		)
		assert_str(problem).override_failure_message("%s: %s" % [step.place, problem]).is_empty()
	elif step.action == MatchRoute.Action.RESCUE:
		assert_str(player.interactor.target.id).is_equal("rescue_potato")
