class_name TestFuse
extends TaskTestSuite
## Carrying the fuse to its panel, between several players (GDD §7.1 and §7.2).

const FUSE: StringName = &"fuse"
const PANEL: StringName = &"fuse_panel"
const ORIGIN: Vector3 = Vector3(0.0, 0.0, -1.0)
const PLACES: Dictionary[StringName, Array] = {
	TaskDraw.FUSE_ITEM: [ORIGIN], TaskDraw.FUSE_PANEL: [Vector3(1.0, 0.0, -1.0)]
}
const HOLD: float = 0.3

## As [player, place], in all the machines.
var _body: CharacterData = GameConfig.characters[GameConfig.INGREDIENT]
var _drops: Array[Array] = []
var _pick_ups: Array[int] = []


func before_test() -> void:
	super()
	_drops.clear()
	_pick_ups.clear()
	EventBus.task_item_dropped.connect(_note_drop)
	EventBus.task_item_picked_up.connect(_note_pick_up)


func after_test() -> void:
	EventBus.task_item_dropped.disconnect(_note_drop)
	EventBus.task_item_picked_up.disconnect(_note_pick_up)
	super()


func test_who_takes_it_puts_it_in_the_panel() -> void:
	var sessions: Array[Node] = await _create_fuse(3)
	await _take(sessions, 1)
	for session: Node in sessions:
		assert_int(_fuse(session).carrier_id).is_equal(_id(sessions[1]))
	_press(sessions[1], _object(sessions[1], PANEL))
	assert_bool(await _until(func() -> bool: return _completed.size() == 3)).is_true()
	assert_array(_completed[0]).is_equal([FUSE, [_id(sessions[1])]])
	for session: Node in sessions:
		assert_bool(_fuse(session).visible).is_false()
		assert_bool(_installed(session)).is_true()


func test_without_the_fuse_nothing_can_be_held() -> void:
	var sessions: Array[Node] = await _create_fuse(3)
	assert_bool(_object(sessions[1], PANEL).is_available_to(_id(sessions[1]))).is_false()
	await _take(sessions, 1)
	# Another player, and also a request that its machine would not send.
	_press(sessions[2], _object(sessions[2], PANEL))
	await get_tree().create_timer(HOLD * 1.5).timeout
	assert_array(_completed).is_empty()


func test_nobody_takes_it_from_who_carries_it() -> void:
	var sessions: Array[Node] = await _create_fuse(3)
	await _take(sessions, 1)
	for session: Node in sessions:
		assert_bool(_object(session, FUSE).is_available_to(_id(sessions[2]))).is_false()
		# It is in front of the eyes of who carries it, and must not hide the panel.
		assert_int(_object(session, FUSE).collision_layer).is_equal(0)
	_press(sessions[2], _object(sessions[2], FUSE))
	await _wait_for_the_host()
	assert_int(_fuse(sessions[0]).carrier_id).is_equal(_id(sessions[1]))
	assert_int(_pick_ups.size()).is_equal(3)


func test_everybody_sees_it_with_who_carries_it() -> void:
	var sessions: Array[Node] = await _create_fuse(2)
	await _take(sessions, 1)
	_bodies[_id(sessions[1])].teleport(Vector3(4.0, 0.0, 3.0))
	await get_tree().process_frame
	await get_tree().process_frame
	for session: Node in sessions:
		var fuse: Vector3 = _fuse(session).global_position
		assert_float(fuse.distance_to(Vector3(4.0, 0.85, 3.0))).is_less(1.0)


func test_who_is_captured_drops_it_there_and_another_takes_it() -> void:
	var sessions: Array[Node] = await _create_fuse(3)
	await _take(sessions, 1)
	var id: int = _id(sessions[1])
	_bodies[id].teleport(Vector3(0.5, 0.0, 0.5))
	await get_tree().process_frame
	await get_tree().process_frame
	EventBus.ingredient_grabbed.emit(id, 1)
	assert_bool(await _until(func() -> bool: return _drops.size() == 3)).is_true()
	assert_int(_drops[0][0]).is_equal(id)
	for session: Node in sessions:
		assert_int(_fuse(session).carrier_id).is_equal(Fuse.NOBODY)
		assert_vector(_fuse(session).global_position).is_equal_approx(
			Vector3(0.5, 0.0, 0.5), Vector3.ONE * 0.01
		)
	_press(sessions[2], _object(sessions[2], FUSE))
	assert_bool(await _until(func() -> bool: return _pick_ups.size() == 6)).is_true()
	assert_int(_fuse(sessions[0]).carrier_id).is_equal(_id(sessions[2]))


func test_it_falls_for_any_reason() -> void:
	var sessions: Array[Node] = await _create_fuse(1)
	var reasons: Array[Callable] = [
		func(id: int) -> void: EventBus.ingredient_eliminated.emit(id, CaptureRules.MARINATED),
		EventBus.ingredient_escaped.emit,
		EventBus.ingredient_knocked_down.emit,
		EventBus.player_left.emit,
	]
	for lose: Callable in reasons:
		await _take(sessions, 0)
		# Something happens to another one.
		lose.call(SessionLink.HOST_ID + 1)
		assert_int(_drops.size()).is_equal(0)
		lose.call(SessionLink.HOST_ID)
		assert_int(_drops.size()).is_equal(1)
		assert_int(_fuse(sessions[0]).carrier_id).is_equal(Fuse.NOBODY)
		_drops.clear()
		_pick_ups.clear()


func test_in_the_air_it_falls_to_what_is_below() -> void:
	var sessions: Array[Node] = await _create_fuse(1)
	await _take(sessions, 0)
	_bodies[1].teleport(Vector3(0.0, 1.3, 0.0))
	await get_tree().process_frame
	await get_tree().process_frame
	EventBus.ingredient_grabbed.emit(1, 1)
	assert_float(_fuse(sessions[0]).global_position.y).is_equal_approx(0.0, 0.01)


func test_where_nobody_can_reach_it_goes_back() -> void:
	var sessions: Array[Node] = await _create_fuse(2)
	await _take(sessions, 1)
	# Out of the level: there is nothing below.
	_tasks(sessions[0]).notify_item_dropped(FUSE, _id(sessions[1]), Vector3(500.0, 0.0, 0.0))
	_wait_on(_fuse(sessions[0]), GameConfig.balance.item_respawn_delay - 0.1)
	assert_float(_fuse(sessions[0]).global_position.x).is_equal(500.0)
	_wait_on(_fuse(sessions[0]), 0.2)
	await _wait_for_the_host()
	for session: Node in sessions:
		assert_vector(_fuse(session).global_position).is_equal_approx(ORIGIN, Vector3.ONE * 0.01)
	# It has not been dropped by anybody.
	assert_int(_drops.size()).is_equal(1)


func test_where_nobody_fits_it_goes_back() -> void:
	var sessions: Array[Node] = await _create_fuse(1)
	var shelf: LevelBlock = auto_free(LevelBlock.new())
	shelf.size = Vector3(2.0, 1.0, 2.0)
	shelf.position = Vector3(3.0, _body.body_height_crouched * 0.5, 3.0)
	add_child(shelf)
	await _wait_for_the_host()
	_tasks(sessions[0]).notify_item_dropped(FUSE, 1, Vector3(3.0, 0.0, 3.0))
	_wait_on(_fuse(sessions[0]), GameConfig.balance.item_respawn_delay + 0.1)
	assert_float(_fuse(sessions[0]).global_position.x).is_equal(ORIGIN.x)


## The centre of who carried it was over the edge: there it touches the counter.
func test_beside_a_counter_it_stays_unless_it_is_enclosed() -> void:
	var sessions: Array[Node] = await _create_fuse(1)
	var place: Vector3 = Vector3(3.0, 0.0, 3.0)
	for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var counter: LevelBlock = auto_free(LevelBlock.new())
		counter.size = Vector3(0.5, 0.9, 0.5)
		# They leave less room than a body needs.
		counter.position = place + side * (0.25 + _body.body_radius * 0.7)
		add_child(counter)
		await _wait_for_the_host()
		_tasks(sessions[0]).notify_item_dropped(FUSE, 1, place)
		_wait_on(_fuse(sessions[0]), GameConfig.balance.item_respawn_delay + 0.1)
		var stays: bool = _fuse(sessions[0]).global_position.is_equal_approx(place)
		# With the fourth one there is no side left.
		assert_bool(stays).override_failure_message(str(side)).is_equal(side != Vector3.BACK)


## There is room for a body at every side, but with a wall in between.
func test_between_thin_walls_it_goes_back() -> void:
	var sessions: Array[Node] = await _create_fuse(1)
	var place: Vector3 = Vector3(3.0, 0.0, 3.0)
	for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var wall: LevelBlock = auto_free(LevelBlock.new())
		wall.size = Vector3(0.05, 0.9, 0.4) if side.z == 0.0 else Vector3(0.4, 0.9, 0.05)
		wall.position = place + side * 0.175
		add_child(wall)
	await _wait_for_the_host()
	_tasks(sessions[0]).notify_item_dropped(FUSE, 1, place)
	_wait_on(_fuse(sessions[0]), GameConfig.balance.item_respawn_delay + 0.1)
	assert_vector(_fuse(sessions[0]).global_position).is_equal_approx(ORIGIN, Vector3.ONE * 0.01)


## The shelf leaves no room on top, and all its sides are inside a place that is closed.
func test_a_side_in_a_closed_place_does_not_count() -> void:
	var sessions: Array[Node] = await _create_fuse(1)
	var place: Vector3 = Vector3(3.0, 0.0, 3.0)
	var shelf: LevelBlock = auto_free(LevelBlock.new())
	shelf.size = Vector3(0.1, 0.1, 0.1)
	shelf.position = place + Vector3.UP * _body.body_height_crouched * 0.8
	add_child(shelf)
	await _wait_for_the_host()
	_tasks(sessions[0]).notify_item_dropped(FUSE, 1, place)
	_wait_on(_fuse(sessions[0]), GameConfig.balance.item_respawn_delay + 0.1)
	assert_vector(_fuse(sessions[0]).global_position).is_equal_approx(place, Vector3.ONE * 0.01)
	for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		_close(place + side * 0.7)
	await _wait_for_the_host()
	_tasks(sessions[0]).notify_item_dropped(FUSE, 1, place)
	_wait_on(_fuse(sessions[0]), GameConfig.balance.item_respawn_delay + 0.1)
	assert_vector(_fuse(sessions[0]).global_position).is_equal_approx(ORIGIN, Vector3.ONE * 0.01)


## Although an ingredient could take it from outside.
func test_in_a_closed_place_it_goes_back() -> void:
	var sessions: Array[Node] = await _create_fuse(1)
	var place: Vector3 = Vector3(3.0, 0.0, 3.0)
	_close(place)
	await _wait_for_the_host()
	_tasks(sessions[0]).notify_item_dropped(FUSE, 1, place)
	_wait_on(_fuse(sessions[0]), GameConfig.balance.item_respawn_delay + 0.1)
	assert_vector(_fuse(sessions[0]).global_position).is_equal_approx(ORIGIN, Vector3.ONE * 0.01)


func test_out_of_the_match_nobody_listens_to_it() -> void:
	var sessions: Array[Node] = await _create_fuse(1)
	var fuse: Fuse = _fuse(sessions[0])
	assert_bool(fuse.taken.has_connections() and fuse.fell.has_connections()).is_true()
	_tasks(sessions[0]).finish()
	assert_bool(fuse.taken.has_connections() or fuse.fell.has_connections()).is_false()


func test_it_takes_the_time_of_the_balance() -> void:
	var sessions: Array[Node] = await _create_match(1, PLACES)
	var seconds: float = _object(sessions[0], PANEL).hold_time
	assert_float(seconds).is_equal(GameConfig.balance.fuse_install_hold)


func test_on_the_floor_it_stays() -> void:
	var sessions: Array[Node] = await _create_fuse(1)
	_tasks(sessions[0]).notify_item_dropped(FUSE, 1, Vector3(2.0, 0.0, 2.0))
	_wait_on(_fuse(sessions[0]), GameConfig.balance.item_respawn_delay * 3.0)
	assert_float(_fuse(sessions[0]).global_position.x).is_equal(2.0)


func test_wrong_messages_change_nothing() -> void:
	var sessions: Array[Node] = await _create_fuse(2)
	var tasks: TaskLink = _tasks(sessions[0])
	tasks.notify_item_dropped(&"dishes", 1, Vector3.ONE)
	tasks.notify_item_dropped(FUSE, 1, Vector3(NAN, 0.0, 0.0))
	tasks.notify_task_completed(FUSE, [1])
	tasks.notify_item_dropped(FUSE, 1, Vector3.ONE)
	_tasks(sessions[1]).finish()
	_tasks(sessions[1]).notify_item_dropped(FUSE, 1, Vector3.ONE)
	assert_array(_drops).is_empty()


func _create_fuse(count: int) -> Array[Node]:
	_add_floor()
	var sessions: Array[Node] = await _create_match(count, PLACES)
	for session: Node in sessions:
		_object(session, PANEL).hold_time = HOLD
	return sessions


## A cube around that place where the objects cannot stay.
func _close(place: Vector3) -> void:
	var area: Area3D = auto_free(Area3D.new())
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = BoxShape3D.new()
	area.add_child(collision)
	area.collision_layer = CollisionLayers.TRIGGERS
	area.add_to_group(Fuse.FORBIDDEN)
	area.position = place
	add_child(area)


func _take(sessions: Array[Node], index: int) -> void:
	_press(sessions[index], _object(sessions[index], FUSE))
	assert_bool(await _until(func() -> bool: return _pick_ups.size() == sessions.size())).is_true()


## That time passes for the fuse, without waiting for it.
func _wait_on(fuse: Fuse, seconds: float) -> void:
	fuse._physics_process(seconds)


func _fuse(session: Node) -> Fuse:
	return _object(session, FUSE).get_parent()


func _installed(session: Node) -> bool:
	var panel: Node = _object(session, PANEL).get_parent()
	return (panel.get_node("Installed") as Node3D).visible


func _note_drop(_task: StringName, player_id: int, place: Vector3) -> void:
	_drops.append([player_id, place])


func _note_pick_up(_task: StringName, player_id: int, _place: Vector3) -> void:
	_pick_ups.append(player_id)
