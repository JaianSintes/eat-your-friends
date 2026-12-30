class_name TestFreightLift
extends TaskTestSuite
## One player holds the lever and another one works inside (GDD §7.2).

const TASK: StringName = TaskBoard.FREIGHT_LIFT
const LEVER: StringName = &"lift_lever"
const MECHANISM: StringName = &"lift_mechanism"
const LIFT: Vector3 = Vector3(10.0, 0.0, 0.0)
const PLACES: Dictionary[StringName, Array] = {
	TaskDraw.LIFT_LEVER: [Vector3(0.0, 0.0, -1.0)], TaskDraw.LIFT: [LIFT]
}
## In front of the mechanism, next to the hatch, on its line and out.
const WORKING: Vector3 = LIFT + Vector3(0.0, 0.0, 0.3)


func test_two_players_complete_it_and_it_stays_open() -> void:
	var sessions: Array[Node] = await _create_match(3, PLACES)
	_shorten(sessions, 0.2)
	_press(sessions[1], _object(sessions[1], LEVER))
	_bodies[_id(sessions[2])].teleport(WORKING)
	await _wait_for_the_host()
	_press(sessions[2], _object(sessions[2], MECHANISM))
	assert_bool(await _until(func() -> bool: return _completed.size() == 3)).is_true()
	for completed: Array in _completed:
		assert_array(completed).is_equal([TASK, [_id(sessions[1]), _id(sessions[2])]])
	_release(sessions[1])
	_bodies[_id(sessions[2])].teleport(Vector3.ZERO)
	await _wait_for_the_host()
	assert_array(_hatches(sessions)).is_equal([true, true, true])
	assert_bool(_object(sessions[1], LEVER).is_available_to(_id(sessions[1]))).is_false()


func _shorten(sessions: Array[Node], seconds: float) -> void:
	for session: Node in sessions:
		_object(session, MECHANISM).hold_time = seconds


## Whether each machine has it open, for the bodies and not only for the eyes.
func _hatches(sessions: Array[Node]) -> Array[bool]:
	var open: Array[bool] = []
	for session: Node in sessions:
		var lift: FreightLift = _object(session, MECHANISM).get_parent()
		var hatch: StaticBody3D = lift.get_node("Hatch")
		assert_bool(hatch.collision_layer == 0).is_equal(lift.is_open)
		assert_bool(Gate.of(hatch).is_open).is_equal(lift.is_open)
		open.append(lift.is_open)
	return open
