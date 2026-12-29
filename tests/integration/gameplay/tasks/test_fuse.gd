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


## It can have another object in its hand.
func test_it_counts_in_any_slot() -> void:
	_spots = [ItemSpot.new(&"salt", Transform3D(Basis.IDENTITY, Vector3(-0.8, 0.0, -1.0)))]
	var sessions: Array[Node] = await _create_fuse(2)
	await _take(sessions, 1)
	await _take(sessions, 1, &"salt")
	_press(sessions[1], _object(sessions[1], PANEL))
	assert_bool(await _until(func() -> bool: return _completed.size() == 2)).is_true()
	assert_int(_carrier_of(sessions[0], &"salt")).is_equal(_id(sessions[1]))


func test_without_the_fuse_nothing_can_be_held() -> void:
	var sessions: Array[Node] = await _create_fuse(3)
	assert_bool(_object(sessions[1], PANEL).is_available_to(_id(sessions[1]))).is_false()
	await _take(sessions, 1)
	# Another player, and also a request that its machine would not send.
	_press(sessions[2], _object(sessions[2], PANEL))
	await get_tree().create_timer(HOLD * 1.5).timeout
	assert_array(_completed).is_empty()


## A modified client that does not say that it lets the key go. Without the disguise it ends.
func test_the_host_stops_who_hides_with_the_key_held() -> void:
	var sessions: Array[Node] = await _create_fuse(2)
	await _take(sessions, 1)
	var body: PlayerBase = _bodies[_id(sessions[1])]
	for is_disguised: bool in [true, false]:
		_press(sessions[1], _object(sessions[1], PANEL))
		await _wait_for_the_host()
		body.is_disguised = is_disguised
		await get_tree().create_timer(HOLD * 2.0).timeout
		assert_int(_completed.size()).is_equal(0 if is_disguised else 2)
		body.is_disguised = false


func test_it_takes_the_time_of_the_balance() -> void:
	var sessions: Array[Node] = await _create_match(1, PLACES)
	var seconds: float = _object(sessions[0], PANEL).hold_time
	assert_float(seconds).is_equal(GameConfig.balance.fuse_install_hold)


func _create_fuse(count: int) -> Array[Node]:
	_add_floor()
	var sessions: Array[Node] = await _create_match(count, PLACES)
	for session: Node in sessions:
		_object(session, PANEL).hold_time = HOLD
	return sessions


func _installed(session: Node) -> bool:
	var panel: Node = _object(session, PANEL).get_parent()
	return (panel.get_node("Installed") as Node3D).visible
