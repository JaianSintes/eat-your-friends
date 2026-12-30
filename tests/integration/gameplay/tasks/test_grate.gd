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


func _create_grate(count: int, total: float = TOTAL) -> Array[Node]:
	var sessions: Array[Node] = await _create_match(count, PLACES)
	for session: Node in sessions:
		_object(session, GRATE).hold_time = total
	return sessions


func _all_have_users(count: int) -> bool:
	return _levels.keys().all(
		func(session: Node) -> bool: return _object(session, GRATE).users.size() == count
	)
