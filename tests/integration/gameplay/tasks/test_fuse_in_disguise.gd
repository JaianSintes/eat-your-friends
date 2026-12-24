class_name TestFuseInDisguise
extends TaskTestSuite
## The fuse in the hands of a disguised mushroom (GDD §4.3): it would hang in the air next to the
## object that its carrier seems to be.

const FUSE: StringName = &"fuse"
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
