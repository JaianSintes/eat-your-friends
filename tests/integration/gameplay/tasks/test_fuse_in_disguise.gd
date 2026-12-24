class_name TestFuseInDisguise
extends TaskTestSuite
## A disguised mushroom with the fuse (GDD §4.3): nobody sees it, because it would hang in the air
## next to the object, and it cannot go on with its panel.

const FUSE: StringName = &"fuse"
const PANEL: StringName = &"fuse_panel"
const HOLD: float = 0.3
const PLACES: Dictionary[StringName, Array] = {
	TaskDraw.FUSE_ITEM: [Vector3(0.0, 0.0, -1.0)], TaskDraw.FUSE_PANEL: [Vector3(1.0, 0.0, -1.0)]
}


func test_nobody_sees_it_until_the_disguise_ends() -> void:
	var sessions: Array[Node] = await _create_carried()
	var body: PlayerBase = _bodies[_id(sessions[1])]
	for is_disguised: bool in [true, false]:
		body.is_disguised = is_disguised
		await get_tree().process_frame
		await get_tree().process_frame
		assert_array(_seen(sessions)).is_equal([not is_disguised, not is_disguised])


func test_on_the_floor_it_is_seen_again() -> void:
	var sessions: Array[Node] = await _create_carried()
	var id: int = _id(sessions[1])
	_bodies[id].is_disguised = true
	await get_tree().process_frame
	await get_tree().process_frame
	EventBus.ingredient_grabbed.emit(id, 1)
	await _wait_for_the_host()
	assert_int(_fuse(sessions[0]).carrier_id).is_equal(Fuse.NOBODY)
	assert_array(_seen(sessions)).is_equal([true, true])


## A modified client that does not say that it lets the key go. Without the disguise it ends.
func test_the_host_stops_who_uses_an_object() -> void:
	var sessions: Array[Node] = await _create_carried()
	var body: PlayerBase = _bodies[_id(sessions[1])]
	for session: Node in sessions:
		_object(session, PANEL).hold_time = HOLD
	for is_disguised: bool in [true, false]:
		_press(sessions[1], _object(sessions[1], PANEL))
		await _wait_for_the_host()
		body.is_disguised = is_disguised
		await get_tree().create_timer(HOLD * 2.0).timeout
		assert_int(_completed.size()).is_equal(0 if is_disguised else 2)
		body.is_disguised = false


## The client carries it.
func _create_carried() -> Array[Node]:
	var sessions: Array[Node] = await _create_match(2, PLACES)
	_press(sessions[1], _object(sessions[1], FUSE))
	await _wait_for_the_host()
	_release(sessions[1])
	for session: Node in sessions:
		assert_int(_fuse(session).carrier_id).is_equal(_id(sessions[1]))
	return sessions


func _seen(sessions: Array[Node]) -> Array[bool]:
	var seen: Array[bool] = []
	for session: Node in sessions:
		seen.append(_fuse(session).visible)
	return seen


func _fuse(session: Node) -> Fuse:
	return _object(session, FUSE).owner
