class_name TestTwinSwitches
extends TaskTestSuite
## Pressing the two switches almost at the same time, between several players (GDD §7.2).

const TASK: StringName = TaskBoard.TWIN_SWITCHES
const PLACES: Dictionary[StringName, Array] = {
	TaskDraw.SWITCH: [Vector3(0.0, 0.0, -1.0), Vector3(1.0, 0.0, -1.0)]
}
## Z of the button in its scene.
const BUTTON_REST: float = -0.28


func test_two_players_press_them_inside_the_window() -> void:
	var sessions: Array[Node] = await _create_match(3, PLACES)
	_press(sessions[1], _object(sessions[1], &"switch_0"))
	await _wait_for_the_host()
	_pass_time(sessions, GameConfig.balance.twin_switch_window - 0.3)
	assert_array(_completed).is_empty()
	_press(sessions[2], _object(sessions[2], &"switch_1"))
	assert_bool(await _until(func() -> bool: return _completed.size() == 3)).is_true()
	for completed: Array in _completed:
		assert_array(completed).is_equal([TASK, [_id(sessions[1]), _id(sessions[2])]])
	# The time of the window does not undo it, and the host does not even say it.
	var resets: Array[bool] = []
	for index: int in 2:
		_switch(sessions[0], index).failed.connect(resets.append.bind(true))
	_pass_time(sessions, GameConfig.balance.twin_switch_window * 2.0)
	await _wait_for_the_host()
	assert_array(resets).is_empty()
	for session: Node in sessions:
		assert_bool(_tasks(session).board.is_completed(TASK)).is_true()
		assert_bool(_switch(session, 0).is_completed and _is_in(session, 0)).is_true()
		assert_bool(_object(session, &"switch_1").is_available_to(1)).is_false()
		for index: int in 2:
			assert_that(_color_of(session, index)).is_equal(TwinSwitch.DONE)


func test_if_the_other_one_is_late_everybody_sees_them_go_back() -> void:
	var sessions: Array[Node] = await _create_match(3, PLACES)
	_press(sessions[1], _object(sessions[1], &"switch_0"))
	await _wait_for_the_host()
	for session: Node in sessions:
		assert_bool(_is_in(session, 0)).is_true()
		assert_that(_color_of(session, 0)).is_equal(TwinSwitch.WAITING)
		assert_bool(_is_in(session, 1)).is_false()
	_pass_time([sessions[0]], GameConfig.balance.twin_switch_window + 0.1)
	await _wait_for_the_host()
	for session: Node in sessions:
		assert_bool(_is_in(session, 0)).is_false()
	# The next one starts again: it is not the second one.
	_press(sessions[2], _object(sessions[2], &"switch_1"))
	await _wait_for_the_host()
	assert_array(_completed).is_empty()
	assert_bool(_is_in(sessions[1], 1)).is_true()
	_press(sessions[1], _object(sessions[1], &"switch_0"))
	assert_bool(await _until(func() -> bool: return _completed.size() == 3)).is_true()


## With delay, a client can think that the time is over before the host does, or after.
func test_only_the_host_counts_the_time() -> void:
	var sessions: Array[Node] = await _create_match(3, PLACES)
	_press(sessions[1], _object(sessions[1], &"switch_0"))
	await _wait_for_the_host()
	_pass_time([sessions[1], sessions[2]], GameConfig.balance.twin_switch_window + 0.1)
	await _wait_for_the_host()
	assert_bool(_is_in(sessions[0], 0) and _is_in(sessions[1], 0)).is_true()
	_press(sessions[2], _object(sessions[2], &"switch_1"))
	assert_bool(await _until(func() -> bool: return _completed.size() == 3)).is_true()


func test_pressing_the_same_one_again_does_not_give_more_time() -> void:
	var sessions: Array[Node] = await _create_match(2, PLACES)
	_press(sessions[0], _object(sessions[0], &"switch_0"))
	_pass_time(sessions, GameConfig.balance.twin_switch_window - 0.3)
	_press(sessions[1], _object(sessions[1], &"switch_0"))
	await _wait_for_the_host()
	assert_int(_switch(sessions[0], 0).press.presser_id).is_equal(_id(sessions[0]))
	_pass_time(sessions, 0.4)
	assert_bool(_is_in(sessions[0], 0)).is_false()


func test_wrong_messages_change_nothing() -> void:
	var sessions: Array[Node] = await _create_match(1, PLACES)
	var tasks: TaskLink = _tasks(sessions[0])
	_press(sessions[0], _object(sessions[0], &"switch_0"))
	tasks.notify_task_reset(&"dishes")
	tasks.notify_task_reset(TaskBoard.FUSE)
	assert_bool(_is_in(sessions[0], 0)).is_true()
	tasks.notify_task_completed(TASK, [1, 2])
	tasks.notify_task_reset(TASK)
	assert_bool(_is_in(sessions[0], 0)).is_true()
	tasks.finish()
	tasks.notify_task_reset(TASK)


## Alone: running from one to the other, even using both from as far as possible.
func test_nobody_arrives_alone_on_time() -> void:
	var balance: BalanceConfig = GameConfig.balance
	var way: float = balance.twin_switch_min_path_distance - balance.interact_ray_length * 2.0
	for character: StringName in GameConfig.characters:
		var data: CharacterData = GameConfig.characters[character]
		if character != GameConfig.CHEF:
			assert_float(data.sprint_speed * balance.twin_switch_window).is_less(way)


## That time passes for the switches of those machines, without waiting for it.
func _pass_time(sessions: Array[Node], seconds: float) -> void:
	for session: Node in sessions:
		for index: int in 2:
			_switch(session, index)._physics_process(seconds)


func _switch(session: Node, index: int) -> TwinSwitch:
	return _object(session, StringName("switch_%d" % index)).get_parent()


func _color_of(session: Node, index: int) -> Color:
	var light: MeshInstance3D = _switch(session, index).get_node("Light")
	return (light.material_override as StandardMaterial3D).albedo_color


## What the player sees.
func _is_in(session: Node, index: int) -> bool:
	var button: Node3D = _switch(session, index).get_node("Button")
	var light: MeshInstance3D = _switch(session, index).get_node("Light")
	var is_in: bool = button.position.z < BUTTON_REST - TwinSwitch.TRAVEL * 0.5
	assert_bool(light.material_override != null).is_equal(is_in)
	return is_in
