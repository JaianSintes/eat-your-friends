class_name TestGestures
extends MovingAbilityTestSuite
## What a machine shows of what the others do (GDD §10.2), without any message for it.

const FAR: Vector3 = Vector3(9.0, 0.0, 9.0)
const POST: PackedScene = preload("res://gameplay/capture/station_post.tscn")


func test_a_jump_is_seen() -> void:
	var sessions: Array[Node] = await _create_pair(&"mushroom", 1, FAR, &"potato")
	assert_array(await _watch(sessions, 1, 20)).is_equal([LookMoves.IDLE])
	(_body(sessions, 1).input as FixedInput).keys.wants_jump = true
	await _wait(1)
	(_body(sessions, 1).input as FixedInput).keys.wants_jump = false
	assert_array(await _watch(sessions, 1, 90)).is_equal(
		[LookMoves.IDLE, LookMoves.JUMP, LookMoves.FALL, LookMoves.LAND, LookMoves.IDLE]
	)


func test_a_dash_is_seen() -> void:
	for user: int in 2:
		var sessions: Array[Node] = await _create_pair(&"steak", user, FAR)
		_use(sessions[user])
		assert_array(await _watch(sessions, user, 40)).contains([LookMoves.DASH])
		await _close(sessions)


func test_who_comes_out_of_an_object_is_seen() -> void:
	var sessions: Array[Node] = await _create_pair(&"mushroom", 1, FAR, &"potato")
	_use(sessions[1])
	await _wait(20)
	for session: Node in sessions:
		_services(session).abilities.cooldowns.advance(100.0)
	_use(sessions[1])
	assert_array(await _watch(sessions, 1, 40)).contains([LookMoves.PLANT])


## From the hands of the chef to its post, and free again.
func test_a_captive_is_seen() -> void:
	var characters: Array[StringName] = [GameConfig.CHEF, &"mushroom"]
	var places: Array[Vector3] = [Vector3(1.0, 0.0, -5.5), Vector3.ZERO]
	var sessions: Array[Node] = await _create_cast(characters, places)
	var shown: PlayerBase = _bodies[sessions[0]][_id(sessions[1])]
	var chef: PlayerBase = _bodies[sessions[1]][_id(sessions[0])]
	_body(sessions, 1).captivity.be_carried(chef)
	assert_array(await _watch(sessions, 0, 60)).is_equal([LookMoves.GRAB, LookMoves.CARRY])
	_body(sessions, 1).captivity.be_placed(Vector3.UP)
	assert_array(await _watch(sessions, 0, 90)).is_equal([LookMoves.PLACE, LookMoves.IDLE])
	shown.captivity.be_carried(_body(sessions, 0))
	assert_array(await _watch(sessions, 1, 60)).is_equal([LookMoves.GRABBED, LookMoves.CARRIED])
	shown.captivity.be_placed(Vector3.UP)
	assert_array(await _watch(sessions, 1, 10)).is_equal([LookMoves.MARINATE])
	shown.captivity.be_released(Vector3.ZERO)
	assert_array(await _watch(sessions, 1, 90)).is_equal([LookMoves.RESCUED, LookMoves.IDLE])


## Who leaves the session disappears before the others know that it is out of the match.
func test_the_chef_does_not_go_on_carrying_who_has_left() -> void:
	var characters: Array[StringName] = [GameConfig.CHEF, &"mushroom", &"potato"]
	var places: Array[Vector3] = [Vector3(1.0, 0.0, -5.5), Vector3.ZERO, FAR]
	var sessions: Array[Node] = await _create_cast(characters, places)
	var prey_id: int = _id(sessions[2])
	for session: Node in [sessions[0], sessions[1]]:
		var link: SessionLink = session.get("_link")
		link.player_left.connect(_remove_body.bind(session))
	_services(sessions[0]).capture.notify_ingredient_grabbed.rpc(prey_id, 1)
	assert_array(await _watch(sessions, 0, 60)).is_equal([LookMoves.GRAB, LookMoves.CARRY])
	sessions[2].call("leave")
	var seen: Array[StringName] = await _watch(sessions, 0, 90)
	assert_str(seen[-1]).is_equal(LookMoves.IDLE)


func test_the_chef_that_smells_or_misses_is_seen() -> void:
	var sessions: Array[Node] = await _create_pair(GameConfig.CHEF, 1, FAR)
	_services(sessions[0]).capture.notify_grab_missed()
	assert_array(await _watch(sessions, 1, 60)).is_equal([LookMoves.MISS, LookMoves.IDLE])
	_services(sessions[1]).smell.press()
	assert_array(await _watch(sessions, 1, 60)).contains([LookMoves.SMELL])


func test_the_vision_is_seen() -> void:
	var sessions: Array[Node] = await _create_pair(&"carrot", 1, FAR, &"potato")
	# There has to be something to look at.
	var post: Node3D = auto_free(POST.instantiate())
	add_child(post)
	_services(sessions[0]).abilities.notify_ability_activated.rpc(_id(sessions[1]), 0)
	assert_array(await _watch(sessions, 1, 10)).contains([LookMoves.LOOK_FAR])


## As the match does it, that also ends its ability: disguised or not, it is seen grabbed.
func test_who_the_chef_grabs_is_seen() -> void:
	var characters: Array[StringName] = [GameConfig.CHEF, &"mushroom"]
	var places: Array[Vector3] = [Vector3(1.0, 0.0, -5.5), Vector3.ZERO]
	for is_disguised: bool in [false, true]:
		var sessions: Array[Node] = await _create_cast(characters, places)
		if is_disguised:
			_use(sessions[1])
			await _wait(20)
		_services(sessions[0]).capture.notify_ingredient_grabbed.rpc(_id(sessions[1]), 1)
		var seen: Array[StringName] = await _watch(sessions, 1, 60)
		assert_array(seen).contains([LookMoves.GRABBED, LookMoves.CARRIED])
		assert_array(seen).not_contains([LookMoves.PLANT])
		await _close(sessions)


func test_who_uses_something_is_seen() -> void:
	var sessions: Array[Node] = await _create_pair(&"mushroom", 1, FAR, &"potato")
	var shown: PlayerBase = _bodies[sessions[0]][_id(sessions[1])]
	shown.interactor.is_using = true
	assert_array(await _watch(sessions, 1, 10)).is_equal([LookMoves.USE])
	shown.interactor.is_using = false
	assert_array(await _watch(sessions, 1, 10)).is_equal([LookMoves.IDLE])


## The animations that the other machine plays of that player in those steps, without repeating.
func _watch(sessions: Array[Node], player: int, steps: int) -> Array[StringName]:
	var shown: PlayerBase = _bodies[sessions[1 - player]][_id(sessions[player])]
	var seen: Array[StringName] = []
	for _step: int in steps:
		await _wait(1)
		var now: StringName = shown.visual.moves.animation
		if seen.is_empty() or seen[-1] != now:
			seen.append(now)
	return seen


## As the match does it.
func _remove_body(player_id: int, session: Node) -> void:
	var body: PlayerBase = _bodies[session][player_id]
	body.queue_free()
	_bodies[session].erase(player_id)
