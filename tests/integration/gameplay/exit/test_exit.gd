class_name TestExit
extends TaskTestSuite
## The door opens with the four tasks, and the free ingredients escape through it (GDD §7.3).

const DOOR: PackedScene = preload("res://gameplay/exit/exit_door.tscn")
const PLACES: Dictionary[StringName, Array] = {TaskDraw.GRATE: [Vector3(20.0, 0.0, 0.0)]}
## Nobody plays it: it only has a body.
const CHEF: int = 99
const INSIDE: Vector3 = Vector3(3.0, 0.0, 0.0)
const TOUCHING: Vector3 = Vector3(0.41, 0.0, 0.0)
const UNDER: Vector3 = Vector3(0.0, 0.0, 1.0)

## In all the machines, in order.
var _heard: Array[String] = []


func before_test() -> void:
	super()
	_heard.clear()
	EventBus.exit_opened.connect(_note_opened)
	EventBus.exit_closed.connect(_note_closed)
	EventBus.ingredient_escaped.connect(_note_escaped)
	EventBus.ingredient_eliminated.connect(_note_eliminated)


func after_test() -> void:
	EventBus.exit_opened.disconnect(_note_opened)
	EventBus.exit_closed.disconnect(_note_closed)
	EventBus.ingredient_escaped.disconnect(_note_escaped)
	EventBus.ingredient_eliminated.disconnect(_note_eliminated)
	super()


func test_the_last_task_opens_it_for_everybody_until_it_closes() -> void:
	var sessions: Array[Node] = await _create_exit(3)
	await _open(sessions)
	assert_array(_heard).is_equal(["opened", "opened", "opened"])
	for session: Node in sessions:
		assert_float(_shutter(session).position.y).is_equal_approx(ExitDoor.OPENING, 0.001)
	_exit(sessions[0])._physics_process(GameConfig.balance.exit_open_duration - 0.5)
	await _wait_for_the_host()
	assert_int(_heard.size()).is_equal(3)
	_exit(sessions[0])._physics_process(0.5)
	await _wait_for_the_host()
	assert_array(_heard.slice(3)).is_equal(["closed", "closed", "closed"])
	for session: Node in sessions:
		assert_float(_shutter(session).position.y).is_equal(0.0)


func test_who_crosses_it_escapes() -> void:
	var sessions: Array[Node] = await _create_exit(3)
	var id: int = _id(sessions[1])
	# Closed, it lets nobody out, even with a body that is where it should not.
	await _move(id, UNDER)
	assert_array(_heard).is_empty()
	await _move(id, INSIDE)
	await _open(sessions)
	await _move(id, TOUCHING)
	assert_int(_heard.size()).is_equal(3)
	await _move(id, UNDER)
	assert_array(_heard.slice(3)).is_equal(
		["escaped %d" % id, "escaped %d" % id, "escaped %d" % id]
	)
	# Every machine knows that it is not free any more: it cannot rescue anybody.
	for session: Node in sessions:
		var statuses: Dictionary = _capture(session).get("_statuses")
		assert_int(statuses[id]).is_equal(CaptureRules.Status.ESCAPED)
	assert_bool(_bodies[id].visible).is_false()
	assert_bool(_bodies[id].captivity.is_active()).is_true()
	assert_int(_rules(sessions).status_of(id)).is_equal(CaptureRules.Status.ESCAPED)
	assert_bool(_rules(sessions).is_anybody_in_play()).is_true()


func test_once_closed_nobody_escapes() -> void:
	var sessions: Array[Node] = await _create_exit(1)
	await _open(sessions)
	_exit(sessions[0])._physics_process(GameConfig.balance.exit_open_duration)
	_exit(sessions[0])._physics_process(ExitRules.LATE)
	await _move(1, UNDER)
	assert_array(_heard).is_equal(["opened", "closed"])


func _create_exit(count: int) -> Array[Node]:
	var sessions: Array[Node] = await _create_match(count, PLACES)
	var find_player: Callable = func(id: int) -> PlayerBase: return _bodies.get(id)
	var chef: PlayerBase = PLAYER.instantiate()
	sessions[0].add_child(chef)
	chef.set_physics_process(false)
	chef.position = Vector3(8.0, 0.0, 0.0)
	_bodies[CHEF] = chef
	var characters: Dictionary[int, StringName] = {CHEF: GameConfig.CHEF}
	for index: int in count:
		characters[_id(sessions[index])] = GameConfig.CHARACTERS[index + 1]
		_bodies[_id(sessions[index])].teleport(INSIDE)
	for session: Node in sessions:
		_levels[session].add_child(DOOR.instantiate())
		_capture(session).begin(find_player, characters)
		_exit(session).begin(_levels[session], find_player)
	await _wait_for_the_host()
	return sessions


## As if the host had just said it to each machine.
func _complete(sessions: Array[Node], task: StringName) -> void:
	for session: Node in sessions:
		_tasks(session).notify_task_completed(task, [1])


func _open(sessions: Array[Node]) -> void:
	for task: StringName in TaskBoard.ALL:
		_complete(sessions, task)
	await _wait_for_the_host()


func _move(player_id: int, place: Vector3) -> void:
	_bodies[player_id].teleport(place)
	await _wait_for_the_host()


func _exit(session: Node) -> ExitLink:
	var services: MatchServices = session.get("services")
	return services.exit


func _capture(session: Node) -> CaptureLink:
	return session.get("capture")


func _rules(sessions: Array[Node]) -> CaptureRules:
	return _capture(sessions[0]).rules


func _door(session: Node) -> ExitDoor:
	return _levels[session].find_children("*", "ExitDoor", true, false)[0]


func _shutter(session: Node) -> Node3D:
	return _door(session).get_node("ExitDoor")


func _note_opened(_duration: float) -> void:
	_heard.append("opened")


func _note_closed() -> void:
	_heard.append("closed")


func _note_escaped(player_id: int) -> void:
	_heard.append("escaped %d" % player_id)


func _note_eliminated(player_id: int, _reason: StringName) -> void:
	_heard.append("eliminated %d" % player_id)
