class_name MovingAbilityTestSuite
extends SessionTestSuite
## An ability that moves its player, between two or more machines. Each one has its own bodies, in
## the same place: the ingredients do not touch each other.

const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")
const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")
## Physics steps until everybody has seen everything.
const LATER: int = 50
## Physics steps until who has been knocked down is up again, for everybody.
const UP_AGAIN: int = 120

## Of each machine, by player.
var _bodies: Dictionary[Node, Dictionary] = {}
var _ended: Array[Array] = []


func before_test() -> void:
	super()
	_bodies.clear()
	_ended.clear()
	_add_floor()
	EventBus.ability_ended.connect(_note_ended)


func after_test() -> void:
	EventBus.ability_ended.disconnect(_note_ended)
	super()


## One of the two machines has that character, at the origin. The other one is in that place.
func _create_pair(
	character: StringName, user: int, place: Vector3, other: StringName = &"mushroom"
) -> Array[Node]:
	var characters: Array[StringName] = [character, other]
	var places: Array[Vector3] = [Vector3.ZERO, place]
	if user == 1:
		characters.reverse()
		places.reverse()
	return await _create_cast(characters, places)


## A machine for each character, in its place. The first one is the host.
func _create_cast(characters: Array[StringName], places: Array[Vector3]) -> Array[Node]:
	var sessions: Array[Node] = await _create_sessions(characters.size())
	var cast: Dictionary[int, StringName] = {}
	for index: int in sessions.size():
		cast[_id(sessions[index])] = characters[index]
	for session: Node in sessions:
		var own: Dictionary[int, PlayerBase] = {}
		for id: int in cast:
			var is_chef: bool = cast[id] == GameConfig.CHEF
			var body: PlayerBase = (CHEF if is_chef else PLAYER).instantiate()
			body.data = GameConfig.characters[cast[id]]
			session.add_child(body)
			body.teleport(places[characters.find(cast[id])])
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
		_services(session).smell.begin(find_player, cast)
	# The host has to hear where each one is.
	await _wait(20)
	return sessions


func _use(session: Node) -> void:
	_services(session).abilities.press()


func _wait(steps: int) -> void:
	for _step: int in steps:
		await get_tree().physics_frame


## The one of that player in its own machine.
## In some furniture there.
func _hide(sessions: Array[Node], user: int, place: Vector3, is_closed: bool) -> void:
	for session: Node in sessions:
		var body: PlayerBase = _bodies[session][_id(sessions[user])]
		body.captivity.be_hidden(place, 0.0, is_closed)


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
	var box: LevelBlock = auto_free(LevelBlock.new())
	box.size = size
	box.position = place - Vector3.UP * size.y * 0.5
	add_child(box)


func _note_ended(player_id: int, ability: StringName) -> void:
	_ended.append([player_id, ability])


## The machines of a case leave, before the ones of the next one.
func _close(sessions: Array[Node]) -> void:
	for session: Node in sessions:
		session.call("leave")
		(session.get_parent() as Node).queue_free()
	_reasons.clear()
	_ended.clear()
	await _wait(1)


## As high as the ones of the kitchen, and 0.8 m deep.
func _add_gap(z: float) -> void:
	_add_box(Vector3(4.0, 1.0, 0.8), Vector3(0.0, GameConfig.ingredient_size.gap_height + 0.5, z))


## Goes crouched to that place, on its line.
func _crouch_to(body: PlayerBase, z: float) -> void:
	var keys: PlayerIntent = (body.input as FixedInput).keys
	keys.wants_crouch = true
	keys.direction = Vector2(0.0, 1.0)
	assert_bool(await _until(func() -> bool: return body.global_position.z <= z)).is_true()
	keys.direction = Vector2.ZERO
	await _wait(10)
	assert_bool(body.is_crouched).is_true()


## Something moves it in the air. It lets the key to crouch go, and runs when it lands.
func _assert_it_lands_standing(body: PlayerBase) -> void:
	var states: StateMachine = body.get_node("StateMachine")
	assert_bool(await _until(func() -> bool: return states.current.name == &"Air")).is_true()
	assert_bool(body.is_crouched).is_false()
	var keys: PlayerIntent = (body.input as FixedInput).keys
	keys.wants_crouch = false
	keys.wants_sprint = true
	keys.direction = Vector2(0.0, 1.0)
	assert_bool(await _until(func() -> bool: return states.current.name == &"Sprint")).is_true()
	await _wait(LATER)
	assert_bool(body.is_crouched).is_false()
