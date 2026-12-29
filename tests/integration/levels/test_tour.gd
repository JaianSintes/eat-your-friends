class_name TestTour
extends GdUnitTestSuite
## The route of tools/instances.py --tour is not blocked in any direction. The steps are the
## ones of the game, but more of them fit in a second.

const KITCHEN: PackedScene = preload("res://levels/kitchen/kitchen.tscn")
const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")
const BELL: PackedScene = preload("res://levels/dev/test_bell.tscn")
const ID: int = 1
const HURRY: int = 32
const LONGEST: float = 50.0
const ZONES: int = 6


func before() -> void:
	Engine.time_scale = HURRY
	Engine.physics_ticks_per_second *= HURRY


func after() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second /= HURRY


func test_the_tour_can_be_finished_in_both_directions() -> void:
	for is_reversed: bool in [false, true]:
		await _tour(is_reversed)


func _tour(is_reversed: bool) -> void:
	var level: Node3D = auto_free(KITCHEN.instantiate())
	add_child(level)
	level.add_child(BELL.instantiate())
	var tour: TourInput = TourInput.new()
	tour.is_reversed = is_reversed
	var player: PlayerBase = PLAYER.instantiate()
	player.add_child(tour)
	level.add_child(player)
	var movement: MovementLink = auto_free(MovementLink.new())
	add_child(movement)
	var service: InteractionLink = auto_free(InteractionLink.new())
	service.get_players = func() -> PackedInt32Array: return PackedInt32Array([ID])
	add_child(service)
	var find_player: Callable = func(_id: int) -> PlayerBase: return player
	service.begin(level, find_player)
	var hideouts: HideoutLink = auto_free(HideoutLink.new())
	hideouts.get_players = service.get_players
	add_child(hideouts)
	hideouts.begin(level, find_player, [ID])
	var spawn: Marker3D = get_tree().get_nodes_in_group(&"spawn_ingredient")[0]
	player.teleport(spawn.global_position)
	player.start(ID, movement, tour)
	player.interactor.pressed.connect(service.press)
	player.interactor.released.connect(service.release)
	for _step: int in int(LONGEST * 60.0):
		await get_tree().physics_frame
		if tour.is_finished():
			break
	(
		assert_bool(tour.is_finished())
		. override_failure_message("stopped at %s" % player.global_position)
		. is_true()
	)
	assert_int(tour.seen_zones().size()).is_equal(ZONES)
	var bell: TestBell = level.get_node("TestBell")
	assert_int(bell.uses).is_equal(1)
	hideouts.finish()
	service.finish()
	level.free()
