class_name TestVision
extends AbilityTestSuite
## Vision of the carrot (GDD §4.3): what it marks, who sees it and when it cannot be used.

const VISION: StringName = &"vision"
const NEAR: Vector3 = Vector3(3.0, 0.0, 0.0)
const FAR: Vector3 = Vector3(7.0, 0.0, 0.0)

var _failures: Array[Node] = []


func before_test() -> void:
	super()
	_failures.clear()


func test_only_the_carrot_sees_the_nearest_pending_task() -> void:
	var sessions: Array[Node] = await _create_vision()
	await _use(sessions[1])
	assert_array(_activated).is_equal(_twice([_id(sessions[1]), VISION]))
	assert_array(_marked(sessions[1])).is_equal([_task(sessions[1], TaskDraw.SWITCH)])
	assert_array(_marked(sessions[0])).is_empty()


func test_it_works_the_same_for_the_host() -> void:
	var sessions: Array[Node] = await _create_vision(0)
	await _use(sessions[0])
	assert_array(_activated).is_equal(_twice([_id(sessions[0]), VISION]))
	assert_array(_marked(sessions[0])).is_equal([_task(sessions[0], TaskDraw.SWITCH)])
	assert_array(_marked(sessions[1])).is_empty()


func test_the_outline_lasts_its_time() -> void:
	var sessions: Array[Node] = await _create_vision()
	await _use(sessions[1])
	var duration: float = GameConfig.abilities[VISION].highlight_duration
	_pass_time(sessions, duration)
	# The frames of the test count too.
	_advance(sessions, duration - 1.0)
	assert_array(_marked(sessions[1])).has_size(1)
	assert_array(_ended).is_empty()
	_advance(sessions, 1.0)
	assert_array(_marked(sessions[1])).is_empty()
	assert_array(_ended).is_equal(_twice([_id(sessions[1]), VISION]))
	# It has been waiting since it started, and not since it ended.
	for session: Node in sessions:
		assert_float(_abilities(session).cooldowns.left_of(_id(sessions[1]))).is_equal_approx(
			GameConfig.abilities[VISION].cooldown - duration, 0.01
		)


## In the order of B3-D34, however near the others are.
func test_a_task_goes_before_who_marinates_and_the_exit_is_the_last() -> void:
	var sessions: Array[Node] = await _create_vision()
	_marinate(sessions)
	for session: Node in sessions:
		_services(session).exit.door.open()
	await _use_again(sessions)
	assert_array(_marked(sessions[1])).is_equal([_task(sessions[1], TaskDraw.SWITCH)])
	_complete_all(sessions)
	await _use_again(sessions)
	assert_array(_marked(sessions[1])).is_equal([_bodies[POTATO]])
	for session: Node in sessions:
		_services(session).capture.notify_ingredient_rescued(POTATO, _id(sessions[0]))
	await _use_again(sessions)
	assert_array(_marked(sessions[1])).is_equal([_services(sessions[1]).exit.door])


func test_a_fuse_that_somebody_carries_does_not_count() -> void:
	var places: Dictionary[StringName, Array] = {TaskDraw.FUSE_ITEM: [NEAR], TaskDraw.GRATE: [FAR]}
	var sessions: Array[Node] = await _create_ability_match(&"carrot", places)
	await _use_again(sessions)
	assert_array(_marked(sessions[1])).is_equal([_item(sessions[1])])
	for session: Node in sessions:
		_items(session).board.give(1, _id(sessions[0]))
	await _use_again(sessions)
	assert_array(_marked(sessions[1])).is_equal([_task(sessions[1], TaskDraw.GRATE)])


func test_without_anything_near_it_warns_and_costs_nothing() -> void:
	var sessions: Array[Node] = await _create_vision()
	for session: Node in sessions:
		_abilities(session).failed.connect(_failures.append.bind(session))
	_bodies[_id(sessions[1])].position = NEAR + Vector3.LEFT * 15.1
	await _use(sessions[1])
	assert_array(_failures).is_equal([sessions[1]])
	assert_array(_activated).is_empty()
	assert_float(_abilities(sessions[0]).cooldowns.left_of(_id(sessions[1]))).is_equal(0.0)
	_bodies[_id(sessions[1])].position = NEAR + Vector3.LEFT * 14.9
	await _use(sessions[1])
	assert_array(_activated).has_size(2)


func test_it_waits_for_the_cooldown() -> void:
	var sessions: Array[Node] = await _create_vision()
	await _use(sessions[1])
	var cooldown: float = GameConfig.abilities[VISION].cooldown
	for session: Node in sessions:
		assert_float(_abilities(session).cooldowns.left_of(_id(sessions[1]))).is_equal(cooldown)
	_pass_time(sessions, cooldown - 0.1)
	await _use(sessions[1])
	assert_array(_activated).has_size(2)
	_pass_time(sessions, 0.2)
	await _use(sessions[1])
	assert_array(_activated).has_size(4)


func test_the_host_refuses_who_cannot_use_it() -> void:
	var sessions: Array[Node] = await _create_vision()
	var lines: CaptureTestSuite.Lines = CaptureTestSuite.Lines.new()
	OS.add_logger(lines)
	var carrot: int = _id(sessions[1])
	_bodies[carrot].can_move = false
	await _use(sessions[1])
	assert_str(lines.text).contains("ignored the one of %d: not_playing" % carrot)
	_bodies[carrot].can_move = true
	lines.text = ""
	_services(sessions[0]).capture.rules.grab(carrot)
	await _use(sessions[1])
	assert_str(lines.text).contains("ignored the one of %d: not_playing" % carrot)
	lines.text = ""
	var statuses: Dictionary = _services(sessions[0]).capture.rules.get("_statuses")
	for status: CaptureRules.Status in [
		CaptureRules.Status.ELIMINATED, CaptureRules.Status.ESCAPED
	]:
		statuses[carrot] = status
		lines.text = ""
		await _use(sessions[1])
		assert_str(lines.text).contains("ignored the one of %d: not_playing" % carrot)
	# As the chef: it has no status.
	statuses.erase(carrot)
	lines.text = ""
	await _use(sessions[1])
	assert_str(lines.text).contains("ignored the one of %d: not_playing" % carrot)
	_abilities(sessions[0]).forget(_id(sessions[0]))
	await _use(sessions[0])
	OS.remove_logger(lines)
	assert_str(lines.text).contains("ignored the one of %d: no_ability" % _id(sessions[0]))
	assert_array(_activated).is_empty()


func test_wrong_messages_change_nothing() -> void:
	var sessions: Array[Node] = await _create_vision()
	var link: AbilityLink = _abilities(sessions[1])
	var carrot: int = _id(sessions[1])
	for choice: int in [-1, 99]:
		link.notify_ability_activated(carrot, choice)
	link.notify_ability_activated(12345, 0)
	link.finish()
	link.notify_ability_activated(carrot, 0)
	link.failed.connect(_failures.append.bind(sessions[1]))
	link.notify_ability_failed()
	assert_array(_activated).is_empty()
	assert_array(_failures).is_empty()
	assert_float(link.cooldowns.left_of(carrot)).is_equal(0.0)


## A switch near, a grate far.
func _create_vision(user: int = 1) -> Array[Node]:
	var places: Dictionary[StringName, Array] = {TaskDraw.SWITCH: [NEAR], TaskDraw.GRATE: [FAR]}
	return await _create_ability_match(&"carrot", places, user)


## Without waiting for the cooldown.
func _use_again(sessions: Array[Node]) -> void:
	_pass_time(sessions, GameConfig.abilities[VISION].cooldown)
	await _use(sessions[1])


## The time of the outline, in all the machines.
func _advance(sessions: Array[Node], seconds: float) -> void:
	for session: Node in sessions:
		var abilities: Dictionary[int, Ability] = _abilities(session).get("_abilities")
		(abilities[_id(sessions[1])] as Vision)._process(seconds)


func _marinate(sessions: Array[Node]) -> void:
	for session: Node in sessions:
		_services(session).capture.notify_ingredient_grabbed(POTATO, 1)
		_services(session).capture.notify_ingredient_placed(POTATO, 0, 90.0)


func _complete_all(sessions: Array[Node]) -> void:
	for session: Node in sessions:
		for object: TaskObject in _services(session).tasks.objects():
			object.complete()


func _task(session: Node, group: StringName) -> TaskObject:
	for object: TaskObject in _services(session).tasks.objects():
		if object.scene_file_path == TaskLink.SCENES[group].resource_path:
			return object
	return null


## The things with an outline in the level of that machine, and the potato.
func _marked(session: Node) -> Array:
	var things: Array[Node3D] = [_bodies[POTATO]]
	things.append_array(_services(session).tasks.objects())
	things.append_array(_items(session).board.items())
	things.append(_services(session).exit.door)
	return things.filter(
		func(thing: Node3D) -> bool:
			return thing.find_children("*", "MeshInstance3D", true, false).any(
				func(mesh: MeshInstance3D) -> bool: return mesh.material_overlay != null
			)
	)


func _twice(event: Array) -> Array:
	return [event, event]
