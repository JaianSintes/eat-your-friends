class_name TestGrate
extends TaskTestSuite
## Sawing the grate between several players (GDD §7.2).

const GRATE: StringName = &"grate"
const PLACES: Dictionary[StringName, Array] = {TaskDraw.GRATE: [Vector3(0.0, 0.0, -1.0)]}
const TOTAL: float = 1.0


func test_the_progress_is_kept_for_the_next_one() -> void:
	var sessions: Array[Node] = await _create_grate(3)
	_press(sessions[1], _object(sessions[1], GRATE))
	assert_bool(await _until(func() -> bool: return _all_have_users(1))).is_true()
	await get_tree().create_timer(TOTAL * 0.6).timeout
	_release(sessions[1])
	assert_bool(await _until(func() -> bool: return _progress.size() == 3)).is_true()
	for noted: Array in _progress:
		assert_float(noted[1]).is_between(TOTAL * 0.55, TOTAL * 0.95)
	assert_array(_completed).is_empty()
	var started_at: int = Time.get_ticks_msec()
	_press(sessions[2], _object(sessions[2], GRATE))
	assert_bool(await _until(func() -> bool: return _completed.size() == 3)).is_true()
	# From the beginning it would take the whole time.
	assert_int(Time.get_ticks_msec() - started_at).is_less(int(TOTAL * 1000.0))
	for noted: Array in _completed:
		assert_array(noted).is_equal([GRATE, [_id(sessions[2])]])


func test_who_leaves_while_sawing_leaves_its_progress() -> void:
	var sessions: Array[Node] = await _create_grate(3)
	_press(sessions[1], _object(sessions[1], GRATE))
	assert_bool(await _until(func() -> bool: return _all_have_users(1))).is_true()
	await get_tree().create_timer(TOTAL * 0.4).timeout
	sessions[1].call("leave")
	_levels.erase(sessions[1])
	assert_bool(await _until(func() -> bool: return _all_have_users(0))).is_true()
	assert_float(_object(sessions[2], GRATE).done).is_greater(TOTAL * 0.35)


func test_only_one_saws_at_a_time() -> void:
	var sessions: Array[Node] = await _create_grate(3)
	_press(sessions[1], _object(sessions[1], GRATE))
	assert_bool(await _until(func() -> bool: return _all_have_users(1))).is_true()
	_press(sessions[2], _object(sessions[2], GRATE))
	await _wait_for_the_host()
	assert_array(Array(_object(sessions[0], GRATE).users)).is_equal([_id(sessions[1])])


func test_a_completed_grate_stays_completed() -> void:
	var sessions: Array[Node] = await _create_grate(2, 0.1)
	_press(sessions[1], _object(sessions[1], GRATE))
	assert_bool(await _until(func() -> bool: return _completed.size() == 2)).is_true()
	assert_bool(_object(sessions[1], GRATE).is_available_to(_id(sessions[1]))).is_false()
	_press(sessions[1], _object(sessions[1], GRATE))
	_press(sessions[0], _object(sessions[0], GRATE))
	await get_tree().create_timer(0.3).timeout
	assert_int(_completed.size()).is_equal(2)
	for session: Node in sessions:
		assert_bool(_tasks(session).board.is_completed(GRATE)).is_true()
		assert_int(_tasks(session).board.count()).is_equal(1)


func test_it_takes_the_time_of_the_balance() -> void:
	var sessions: Array[Node] = await _create_match(1, PLACES)
	var seconds: float = _object(sessions[0], GRATE).hold_time
	assert_float(seconds).is_equal(GameConfig.balance.grate_total_time)


func test_the_bars_show_the_progress() -> void:
	var sessions: Array[Node] = await _create_grate(2)
	var object: Interactable = _object(sessions[1], GRATE)
	for case: Array in [[0.0, 5], [0.5, 3], [1.0, 0]]:
		var seconds: float = case[0]
		object.set_users([], [], seconds)
		assert_int(_visible_bars(object)).is_equal(case[1])


func test_a_client_completes_nothing_on_its_own() -> void:
	var sessions: Array[Node] = await _create_grate(2)
	_object(sessions[1], GRATE).announce_use(_id(sessions[1]))
	await _wait_for_the_host()
	assert_array(_completed).is_empty()


func test_out_of_the_match_the_messages_are_ignored() -> void:
	var sessions: Array[Node] = await _create_grate(2)
	_tasks(sessions[1]).finish()
	_tasks(sessions[1]).notify_task_completed(GRATE, [1])
	_tasks(sessions[0]).notify_task_completed(&"dishes", [1])
	assert_array(_completed).is_empty()


func test_every_match_starts_with_nothing_done() -> void:
	var sessions: Array[Node] = await _create_grate(1)
	_tasks(sessions[0]).notify_task_completed(GRATE, [1])
	assert_int(_tasks(sessions[0]).board.count()).is_equal(1)
	_tasks(sessions[0]).begin(_levels[sessions[0]], Callable())
	assert_int(_tasks(sessions[0]).board.count()).is_equal(0)


func _create_grate(count: int, total: float = TOTAL) -> Array[Node]:
	var sessions: Array[Node] = await _create_match(count, PLACES)
	for session: Node in sessions:
		_object(session, GRATE).hold_time = total
	return sessions


func _all_have_users(count: int) -> bool:
	return _levels.keys().all(
		func(session: Node) -> bool: return _object(session, GRATE).users.size() == count
	)


func _visible_bars(object: Interactable) -> int:
	var bars: Array[Node] = object.get_parent().get_node("Bars").get_children()
	return bars.filter(func(bar: Node3D) -> bool: return bar.visible).size()
