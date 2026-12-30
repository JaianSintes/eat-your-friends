class_name TestFuse
extends TaskTestSuite
## Carrying the fuse to its panel, between several players (GDD §7.1 and §7.2).

const FUSE: StringName = &"fuse"
const PANEL: StringName = &"fuse_panel"
const PLACES: Dictionary[StringName, Array] = {
	TaskDraw.FUSE_ITEM: [Vector3(0.0, 0.0, -1.0)], TaskDraw.FUSE_PANEL: [Vector3(1.0, 0.0, -1.0)]
}
const HOLD: float = 0.3


func test_who_takes_it_puts_it_in_the_panel() -> void:
	var sessions: Array[Node] = await _create_fuse(3)
	await _take(sessions, 1)
	_press(sessions[1], _object(sessions[1], PANEL))
	assert_bool(await _until(func() -> bool: return _completed.size() == 3)).is_true()
	assert_array(_completed[0]).is_equal([FUSE, [_id(sessions[1])]])
	for session: Node in sessions:
		assert_int(_carrier_of(session)).is_equal(0)
		assert_bool(_item(session).visible).is_false()
		assert_bool(_installed(session)).is_true()


func _create_fuse(count: int) -> Array[Node]:
	_add_floor()
	var sessions: Array[Node] = await _create_match(count, PLACES)
	for session: Node in sessions:
		_object(session, PANEL).hold_time = HOLD
	return sessions


func _installed(session: Node) -> bool:
	var panel: Node = _object(session, PANEL).get_parent()
	return (panel.get_node("Installed") as Node3D).visible
