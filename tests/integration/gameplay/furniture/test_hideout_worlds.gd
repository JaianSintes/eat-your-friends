class_name TestHideoutWorlds
extends SessionTestSuite
## A chef that opens some furniture on its way (GDD §7.5), with the host and the chef in their own
## worlds: each one has its own door, and the host sees the chef a bit late.

const HIDEOUT: PackedScene = preload("res://gameplay/furniture/hideout.tscn")
const CHEF_SCENE: PackedScene = preload("res://entities/chef/chef.tscn")
## In front of the chef, that looks to -Z.
const PLACE: Vector3 = Vector3(0.0, 0.1, -3.0)
const AHEAD: Vector2 = Vector2(0.0, 1.0)
const SECOND: int = 60
## Metres from the front.
const FREE: float = 1.5

var _chefs: Array[Chef] = []
var _hideouts: Array[Hideout] = []


func before_test() -> void:
	super()
	_chefs.clear()
	_hideouts.clear()


## A locker, a cupboard and a drawer, used from several places without stopping.
func test_the_chef_gets_out_of_the_door_that_it_opens_on_its_way(
	doors: int, metres: float, _test_parameters: Array = [[1, 1.0], [1, 0.7], [2, 0.9], [0, 1.2]]
) -> void:
	var sessions: Array[Node] = await _create_worlds(doors)
	var chef: Chef = _chefs[1]
	var keys: PlayerIntent = (chef.input as FixedInput).keys
	keys.direction = AHEAD
	assert_bool(await _until(func() -> bool: return _way_of(chef) <= metres)).is_true()
	_open(sessions[1])
	await _wait(SECOND * 2)
	assert_bool(_hideouts[0].is_open and _hideouts[1].is_open).is_true()
	keys.direction = -AHEAD
	await _wait(SECOND)
	assert_float(_way_of(chef)).is_greater(FREE)
	assert_float(_way_of(_chefs[0])).is_greater(FREE)
	assert_int(chef.sync.corrections).is_equal(0)


## With the door open for a while, a modified client does not go through it, not even after
## leaning on it.
func test_who_is_not_on_its_way_does_not_go_through_an_open_door() -> void:
	var sessions: Array[Node] = await _create_worlds(0)
	var chef: Chef = _chefs[1]
	var keys: PlayerIntent = (chef.input as FixedInput).keys
	keys.direction = AHEAD
	assert_bool(await _until(func() -> bool: return _way_of(chef) <= FREE)).is_true()
	keys.direction = Vector2.ZERO
	await _wait(SECOND)
	_open(sessions[1])
	await _wait(SECOND)
	assert_bool(_hideouts[0].is_open).is_true()
	keys.direction = AHEAD
	await _wait(SECOND * 3)
	var inside: Vector3 = PLACE + Vector3(0.0, -0.1, 0.4)
	assert_float(_way_of(chef)).is_greater(0.8)
	assert_bool(_chefs[0].probe.fits_at(_chefs[0].global_position)).is_true()
	assert_bool(_chefs[0].probe.fits_at(inside)).is_false()


func _create_worlds(doors: int) -> Array[Node]:
	var sessions: Array[Node] = await _create_sessions(2)
	var id: int = _id(sessions[1])
	for session: Node in sessions:
		var world: SubViewport = SubViewport.new()
		world.own_world_3d = true
		session.add_child(world)
		var ground: LevelBlock = LevelBlock.new()
		ground.size = Vector3(50.0, 1.0, 50.0)
		ground.position.y = -1.0
		world.add_child(ground)
		var hideout: Hideout = HIDEOUT.instantiate()
		hideout.doors = doors
		hideout.position = PLACE
		hideout.drawer_depth = 0.5
		world.add_child(hideout)
		_hideouts.append(hideout)
		var block: LevelBlock = LevelBlock.new()
		block.size = Vector3(3.0, 1.0, 1.0)
		block.collision_layer = CollisionLayers.WORLD_PROPS
		block.position = PLACE + Vector3(0.0, -0.1, -0.5)
		world.add_child(block)
		var chef: Chef = CHEF_SCENE.instantiate()
		world.add_child(chef)
		_chefs.append(chef)
		var source: FixedInput = null
		if id == _id(session):
			source = FixedInput.new()
			chef.add_child(source)
		var movement: MovementLink = session.get("movement")
		chef.start(id, movement, source)
		var find_player: Callable = func(player: int) -> PlayerBase:
			return chef if player == id else null
		var services: MatchServices = session.get("services")
		services.interaction.begin(world, find_player)
		services.hideouts.begin(world, find_player, [id])
	await _wait(20)
	return sessions


func _open(session: Node) -> void:
	var services: MatchServices = session.get("services")
	var object: Interactable = _hideouts[1].interactable
	services.interaction.press(object, object.global_position + Vector3.UP * 0.4, 1)


## Metres from the middle of the chef to the front of the furniture.
func _way_of(chef: Chef) -> float:
	return chef.global_position.z - PLACE.z


func _wait(steps: int) -> void:
	for _step: int in steps:
		await get_tree().physics_frame


func _id(session: Node) -> int:
	return session.multiplayer.get_unique_id()
