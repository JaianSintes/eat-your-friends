class_name TestDash
extends SessionTestSuite
## Dash of the steak (GDD §4.3) between two machines. Each one has its own bodies in the same
## place: the ingredients do not touch each other.

const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")
const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")
const AHEAD: Vector3 = Vector3(0.0, 0.0, -2.0)
const RIGHT: float = -PI * 0.5
## Physics steps until everybody has seen everything.
const LATER: int = 50

## Of each machine, by player.
var _bodies: Dictionary[Node, Dictionary] = {}
var _ended: Array[Array] = []
var _dash: AbilityData = GameConfig.abilities[&"dash"]


func before_test() -> void:
	super()
	_bodies.clear()
	_ended.clear()
	_add_floor()
	EventBus.ability_ended.connect(_note_ended)


func after_test() -> void:
	EventBus.ability_ended.disconnect(_note_ended)
	super()


func test_it_goes_its_distance_in_its_time() -> void:
	var sessions: Array[Node] = await _create_match(0, Vector3(5.0, 0.0, 5.0))
	_use(sessions[0])
	await _wait(1)
	var steps: int = 0
	while _state_of(sessions, 0) == &"UsingAbility":
		steps += 1
		await _wait(1)
	assert_float(_place(sessions, 0).z).is_equal_approx(-_dash.distance, 0.01)
	var seconds: float = float(steps) / Engine.physics_ticks_per_second
	assert_float(seconds).is_equal_approx(_dash.duration, 0.04)
	await _wait(LATER)
	assert_float(_place(sessions, 0).z).is_equal_approx(-_dash.distance, 0.01)
	assert_array(_ended).is_equal([[_id(sessions[0]), &"dash"], [_id(sessions[0]), &"dash"]])


## The steak is the host, and then a client.
func test_it_pushes_who_it_goes_through_and_nobody_is_corrected() -> void:
	for steak: int in 2:
		var sessions: Array[Node] = await _create_match(steak, AHEAD)
		_use(sessions[steak])
		await _wait(LATER)
		assert_float(_place(sessions, steak).z).is_equal_approx(-_dash.distance, 0.01)
		assert_float(_place(sessions, 1 - steak).z).is_equal_approx(
			AHEAD.z - _dash.push_distance, 0.01
		)
		assert_float(_place(sessions, 1 - steak).x).is_equal_approx(0.0, 0.01)
		assert_int(_corrections(sessions)).is_equal(0)
		assert_str(_state_of(sessions, 1 - steak)).is_equal(&"Idle")
		for session: Node in sessions:
			session.call("leave")
			(session.get_parent() as Node).queue_free()
		_reasons.clear()
		await _wait(1)


func test_only_the_dash_pushes_and_not_who_runs_after_it() -> void:
	var potato: Vector3 = Vector3(4.0, 0.0, -2.0)
	var sessions: Array[Node] = await _create_match(1, potato)
	var steak: PlayerBase = _body(sessions, 1)
	steak.input.yaw = RIGHT
	_use(sessions[1])
	assert_bool(await _until(func() -> bool: return steak.global_position.x > 3.9)).is_true()
	steak.input.yaw = 0.0
	(steak.input as FixedInput).keys.direction = Vector2(0.0, 1.0)
	(steak.input as FixedInput).keys.wants_sprint = true
	await _wait(LATER)
	assert_float(steak.global_position.z).is_less(potato.z - 1.0)
	assert_vector(_place(sessions, 0)).is_equal_approx(potato, Vector3.ONE * 0.01)
	assert_int(_corrections(sessions)).is_equal(0)


## Crouched, the limit of the host is much lower than the push.
func test_who_goes_crouched_is_not_corrected_either() -> void:
	var sessions: Array[Node] = await _create_match(0, AHEAD)
	var keys: PlayerIntent = (_body(sessions, 1).input as FixedInput).keys
	keys.wants_crouch = true
	keys.direction = Vector2(0.0, 1.0)
	await _wait(60)
	_body(sessions, 0).teleport(_place(sessions, 1) + Vector3.BACK)
	var start: float = _place(sessions, 1).z
	_use(sessions[0])
	await _wait(LATER)
	assert_float(_place(sessions, 1).z).is_less(start - _dash.push_distance - 0.5)
	assert_int(_corrections(sessions)).is_equal(0)


func test_who_is_higher_is_not_pushed() -> void:
	var above: Vector3 = Vector3(0.0, 1.5, -2.0)
	_add_box(Vector3(2.0, 0.1, 2.0), above + Vector3.DOWN * 0.05)
	var sessions: Array[Node] = await _create_match(1, above)
	_use(sessions[1])
	await _wait(LATER)
	assert_float(_place(sessions, 1).z).is_equal_approx(-_dash.distance, 0.01)
	assert_vector(_place(sessions, 0)).is_equal_approx(above, Vector3.ONE * 0.02)


func test_a_captured_one_is_not_pushed() -> void:
	var sessions: Array[Node] = await _create_match(1, AHEAD)
	var statuses: Dictionary = _services(sessions[0]).capture.rules.get("_statuses")
	statuses[_id(sessions[0])] = CaptureRules.Status.MARINATING
	_use(sessions[1])
	await _wait(LATER)
	assert_float(_place(sessions, 1).z).is_equal_approx(-_dash.distance, 0.01)
	assert_vector(_place(sessions, 0)).is_equal_approx(AHEAD, Vector3.ONE * 0.01)


func test_a_wall_stops_both() -> void:
	_add_box(Vector3(6.0, 3.0, 1.0), Vector3(0.0, 1.5, -3.5))
	var sessions: Array[Node] = await _create_match(1, AHEAD)
	_use(sessions[1])
	await _wait(LATER)
	for player: int in 2:
		assert_float(_place(sessions, player).z).is_equal_approx(-2.7, 0.05)
	assert_int(_corrections(sessions)).is_equal(0)


func test_the_chef_stops_it_and_does_not_move() -> void:
	var chef: Chef = auto_free(CHEF.instantiate())
	add_child(chef)
	chef.set_physics_process(false)
	chef.position = Vector3(0.2, 0.0, -2.5)
	var sessions: Array[Node] = await _create_match(1, Vector3(5.0, 0.0, 5.0))
	_use(sessions[1])
	await _wait(LATER)
	var apart: float = _place(sessions, 1).distance_to(chef.position)
	assert_float(apart).is_between(0.8, 1.1)
	assert_vector(chef.position).is_equal(Vector3(0.2, 0.0, -2.5))
	assert_int(_corrections(sessions)).is_equal(0)


func test_the_chef_stops_who_is_pushed() -> void:
	var chef: Chef = auto_free(CHEF.instantiate())
	add_child(chef)
	chef.set_physics_process(false)
	chef.position = Vector3(0.0, 0.0, -4.0)
	var sessions: Array[Node] = await _create_match(1, AHEAD)
	_use(sessions[1])
	await _wait(LATER)
	assert_float(_place(sessions, 0).z).is_between(-3.21, -2.9)
	assert_float(_place(sessions, 0).x).is_equal_approx(0.0, 0.01)


func test_wrong_pushes_change_nothing() -> void:
	var sessions: Array[Node] = await _create_match(1, AHEAD)
	var link: AbilityLink = _services(sessions[0]).abilities
	link.notify_pushed(Vector3(NAN, 0.0, 0.0), 5.0)
	for speed: float in [0.0, -1.0, NAN, INF]:
		link.notify_pushed(Vector3.RIGHT, speed)
	link.finish()
	link.notify_pushed(Vector3.RIGHT, 5.0)
	await _wait(5)
	assert_vector(_place(sessions, 0)).is_equal_approx(AHEAD, Vector3.ONE * 0.01)


## One of the two machines is the steak, at the origin, and the other one the potato.
func _create_match(steak: int, potato: Vector3) -> Array[Node]:
	var sessions: Array[Node] = await _create_sessions(2)
	var cast: Dictionary[int, StringName] = {_id(sessions[steak]): &"steak"}
	cast[_id(sessions[1 - steak])] = &"potato"
	for session: Node in sessions:
		var own: Dictionary[int, PlayerBase] = {}
		for id: int in cast:
			var body: PlayerBase = PLAYER.instantiate()
			body.data = GameConfig.characters[cast[id]]
			session.add_child(body)
			body.teleport(Vector3.ZERO if cast[id] == &"steak" else potato)
			var source: FixedInput = null
			if id == _id(session):
				source = FixedInput.new()
				body.add_child(source)
			var movement: MovementLink = session.get("movement")
			body.start(id, movement, source)
			own[id] = body
		_bodies[session] = own
		var find_player: Callable = func(id: int) -> PlayerBase: return own.get(id)
		_services(session).capture.begin(find_player, cast)
		_services(session).abilities.begin(find_player, cast)
	# The host has to hear where each one is.
	await _wait(20)
	return sessions


func _use(session: Node) -> void:
	_services(session).abilities.press()


func _wait(steps: int) -> void:
	for _step: int in steps:
		await get_tree().physics_frame


## The one of that player in its own machine.
func _body(sessions: Array[Node], player: int) -> PlayerBase:
	return _bodies[sessions[player]][_id(sessions[player])]


func _place(sessions: Array[Node], player: int) -> Vector3:
	return _body(sessions, player).global_position


func _state_of(sessions: Array[Node], player: int) -> StringName:
	return (_body(sessions, player).get_node("StateMachine") as StateMachine).current.name


func _corrections(sessions: Array[Node]) -> int:
	var total: int = 0
	for body: PlayerBase in _bodies[sessions[0]].values():
		total += body.sync.corrections
	return total


func _services(session: Node) -> MatchServices:
	return session.get("services")


func _id(session: Node) -> int:
	return session.multiplayer.get_unique_id()


func _add_box(size: Vector3, place: Vector3) -> void:
	var box: GreyBlock = auto_free(GreyBlock.new())
	box.size = size
	box.position = place - Vector3.UP * size.y * 0.5
	add_child(box)


func _note_ended(player_id: int, ability: StringName) -> void:
	_ended.append([player_id, ability])
