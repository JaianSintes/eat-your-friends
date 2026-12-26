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


func test_each_task_turns_on_its_light() -> void:
	var sessions: Array[Node] = await _create_exit(2)
	for index: int in 3:
		_complete(sessions, TaskBoard.ALL[index])
		for session: Node in sessions:
			var lit: Array[bool] = []
			for light: MeshInstance3D in _door(session).get_node("Lights").get_children():
				lit.append(light.material_override != null)
			assert_array(lit).is_equal([true, index >= 1, index >= 2, false])
	await _wait_for_the_host()
	assert_array(_heard).is_empty()


func test_the_last_task_opens_it_for_everybody_until_it_closes() -> void:
	var sessions: Array[Node] = await _create_exit(3)
	await _open(sessions)
	assert_array(_heard).is_equal(["opened", "opened", "opened"])
	# The alarm: one for each machine, and here they share the loudspeakers.
	assert_int(AudioManager.playing().size()).is_equal(3)
	AudioManager.stop_sounds()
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


func test_nobody_hears_that_it_opens_before_the_last_task() -> void:
	var sessions: Array[Node] = await _create_exit(3)
	for task: StringName in TaskBoard.ALL:
		if task != TaskBoard.GRATE:
			_complete(sessions, task)
	var note: Callable = func(_task: StringName, _ids: PackedInt32Array) -> void:
		_heard.append("completed")
	EventBus.task_completed.connect(note)
	for grate: Grate in _levels[sessions[0]].find_children("*", "Grate", true, false):
		grate.finished.emit(PackedInt32Array([1]))
	await _wait_for_the_host()
	EventBus.task_completed.disconnect(note)
	assert_int(_heard.count("completed")).is_equal(3)
	assert_int(_heard.count("opened")).is_equal(3)
	for index: int in _heard.size():
		var before_it: Array[String] = _heard.slice(0, index)
		if _heard[index] == "opened":
			assert_int(before_it.count("completed")).is_greater(before_it.count("opened"))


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


## It saw it open until the message arrived, and what it did until then arrives even later.
func test_the_host_accepts_who_was_crossing_when_it_closed() -> void:
	_add_floor()
	var sessions: Array[Node] = await _create_exit(2)
	var id: int = _id(sessions[1])
	assert_array(await _walk(id, INSIDE, UNDER, 0.2)).contains([&"inside something solid"])
	await _open(sessions)
	# Only the movement matters here: nobody looks at who crosses.
	_exit(sessions[0]).set_physics_process(false)
	assert_array(await _walk(id, INSIDE, UNDER, 0.2)).is_empty()
	for session: Node in sessions:
		_exit(session).notify_exit_closed()
	assert_array(await _walk(id, INSIDE * 0.5, UNDER, 0.2)).is_empty()
	_let_the_gates_forget(sessions)
	assert_array(await _walk(id, INSIDE, UNDER, 0.2)).contains([&"inside something solid"])


func test_a_captured_one_does_not_escape() -> void:
	var sessions: Array[Node] = await _create_exit(2)
	var id: int = _id(sessions[1])
	await _open(sessions)
	_rules(sessions).grab(id)
	# The chef looks at the side: its prey is right under the shutter.
	await _move(CHEF, UNDER + Vector3.BACK * Captivity.ARMS_LENGTH)
	# Its body has no layer while it is carried, but the rules are the ones that decide.
	_bodies[id].collision_layer = CollisionLayers.INGREDIENTS
	await _wait_for_the_host()
	assert_bool(_door(sessions[0]).find_crossing().has(_bodies[id])).is_true()
	assert_array(_heard).not_contains(["escaped %d" % id])


## Nobody could rescue the captured one: it is out just after (GDD §3.3).
func test_the_last_free_one_escapes_before_the_captured_ones_are_out() -> void:
	var sessions: Array[Node] = await _create_exit(2)
	var id: int = _id(sessions[1])
	await _open(sessions)
	_rules(sessions).grab(id)
	_heard.clear()
	await _move(1, UNDER)
	(
		assert_array(_heard.filter(func(what: String) -> bool: return not what.contains("clos")))
		. is_equal(["escaped 1", "eliminated %d" % id, "escaped 1", "eliminated %d" % id])
	)
	assert_bool(_rules(sessions).is_anybody_in_play()).is_false()
	assert_bool(_rules(sessions).chef_wins()).is_true()


func test_a_message_out_of_the_match_changes_nothing() -> void:
	var sessions: Array[Node] = await _create_exit(1)
	var exit: ExitLink = _exit(sessions[0])
	var lines: CaptureTestSuite.Lines = CaptureTestSuite.Lines.new()
	OS.add_logger(lines)
	for duration: float in [0.0, -1.0, NAN] as Array[float]:
		lines.text = ""
		exit.notify_exit_opened(duration)
		assert_str(lines.text).contains("[exit] ignored the opening")
	OS.remove_logger(lines)
	assert_float(_shutter(sessions[0]).position.y).is_equal(0.0)
	exit.finish()
	exit.notify_exit_opened(30.0)
	exit.notify_exit_closed()
	exit.notify_ingredient_escaped(1)
	exit.show_task(TaskBoard.FUSE, 4)
	assert_array(_heard).is_empty()


func test_only_an_ingredient_of_the_match_can_escape() -> void:
	var sessions: Array[Node] = await _create_exit(1)
	var lines: CaptureTestSuite.Lines = CaptureTestSuite.Lines.new()
	OS.add_logger(lines)
	for id: int in [999, CHEF]:
		_exit(sessions[0]).notify_ingredient_escaped(id)
		assert_str(lines.text).contains("ignored the state of %d" % id)
	lines.text = ""
	_capture(sessions[0]).finish()
	_exit(sessions[0]).notify_ingredient_escaped(999)
	OS.remove_logger(lines)
	assert_str(lines.text).is_empty()
	assert_array(_heard).is_empty()


## The bodies of the real characters, against the real shutter.
func test_only_the_ingredients_fit_under_the_shutter() -> void:
	var sessions: Array[Node] = await _create_exit(1)
	assert_array(_who_fits()).is_empty()
	await _open(sessions)
	assert_array(_who_fits()).is_equal([&"mushroom", &"potato", &"carrot", &"steak"])


## Crouched, which is when they are the smallest.
func _who_fits() -> Array[StringName]:
	var fitting: Array[StringName] = []
	for character: StringName in GameConfig.CHARACTERS:
		var data: CharacterData = GameConfig.characters[character]
		var is_chef: bool = character == GameConfig.CHEF
		var body: CapsuleShape3D = CapsuleShape3D.new()
		body.radius = data.body_radius
		body.height = data.body_height_crouched if is_chef else data.body_height
		var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
		query.shape = body
		query.transform.origin = Vector3.UP * (body.height * 0.5 + 0.05)
		query.collision_mask = CollisionLayers.WORLD
		if get_viewport().world_3d.direct_space_state.intersect_shape(query, 1).is_empty():
			fitting.append(character)
	return fitting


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
