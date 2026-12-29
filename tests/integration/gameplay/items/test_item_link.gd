class_name TestItemLink
extends ItemTestSuite
## Taking, choosing and dropping the objects, between several players (GDD §7.4).


func test_what_is_taken_goes_to_the_hand_in_every_machine() -> void:
	var sessions: Array[Node] = await _create_items(2)
	var id: int = _id(sessions[1])
	await _take(sessions, 1, SALT)
	await _take(sessions, 1, PLATE)
	for session: Node in sessions:
		assert_array(_slots(session, id)).is_equal([PLATE, SALT])
		assert_bool(_item(session, PLATE).visible).is_true()
		# In a slot it is not seen.
		assert_bool(_item(session, SALT).visible).is_false()
		# In front of the eyes of who carries it, it must not hide anything.
		assert_int(_item(session, PLATE).interactable.collision_layer).is_equal(0)


func test_with_its_slots_full_it_takes_nothing_more() -> void:
	var sessions: Array[Node] = await _create_items(2)
	await _take(sessions, 1, SALT)
	await _take(sessions, 1, PLATE)
	assert_int(_items(sessions[1]).board.pockets_of(_id(sessions[1])).size()).is_equal(2)
	assert_bool(_item(sessions[1], KNIFE).interactable.is_available_to(_id(sessions[1]))).is_false()
	_press(sessions[1], _item(sessions[1], KNIFE).interactable)
	await _wait_for_the_host()
	assert_int(_carrier_of(sessions[0], KNIFE)).is_equal(0)


func test_nobody_takes_it_from_who_carries_it() -> void:
	var sessions: Array[Node] = await _create_items(3)
	await _take(sessions, 1, SALT)
	assert_bool(_item(sessions[2], SALT).interactable.is_available_to(_id(sessions[2]))).is_false()
	_press(sessions[2], _item(sessions[2], SALT).interactable)
	await _wait_for_the_host()
	assert_int(_carrier_of(sessions[0], SALT)).is_equal(_id(sessions[1]))


func test_everybody_sees_what_it_changes_to() -> void:
	var sessions: Array[Node] = await _create_items(2)
	await _take(sessions, 1, SALT)
	await _take(sessions, 1, PLATE)
	_items(sessions[1]).choose(0)
	await _wait_for_the_host()
	for session: Node in sessions:
		assert_array(_slots(session, _id(sessions[1]))).is_equal([SALT, PLATE])
		assert_bool(_item(session, SALT).visible).is_true()
		assert_bool(_item(session, PLATE).visible).is_false()


func test_only_the_one_in_the_hand_is_dropped_in_front() -> void:
	var sessions: Array[Node] = await _create_items(2)
	var id: int = _id(sessions[1])
	await _take(sessions, 1, SALT)
	await _take(sessions, 1, PLATE)
	_bodies[id].head().rotation.y = PI * 0.5
	_items(sessions[1]).drop()
	assert_bool(await _until(func() -> bool: return _drops.size() == 2)).is_true()
	assert_array(_drops[0].slice(0, 2)).is_equal([PLATE, id])
	for session: Node in sessions:
		assert_array(_slots(session, id)).is_equal([SALT])
		assert_vector(_item(session, PLATE).resting_place()).is_equal_approx(
			Vector3(-GameConfig.balance.item_drop_distance, 0.0, 0.0), Vector3.ONE * 0.05
		)
	# Its hand is empty now.
	_items(sessions[1]).drop()
	await _wait_for_the_host()
	assert_int(_drops.size()).is_equal(2)


func test_it_falls_on_this_side_of_a_wall() -> void:
	var sessions: Array[Node] = await _create_items(1)
	await _take(sessions, 0, PLATE)
	var wall: LevelBlock = auto_free(LevelBlock.new())
	wall.size = Vector3(3.0, 3.0, 0.1)
	wall.position = Vector3(0.0, 0.0, -0.35)
	add_child(wall)
	await _wait_for_the_host()
	_items(sessions[0]).drop()
	await _wait_for_the_host()
	assert_float(_item(sessions[0], PLATE).resting_place().z).is_between(-0.3, -0.1)


func test_who_is_captured_loses_everything_there_and_another_takes_it() -> void:
	var sessions: Array[Node] = await _create_items(3)
	var id: int = _id(sessions[1])
	await _take(sessions, 1, SALT)
	await _take(sessions, 1, PLATE)
	_bodies[id].teleport(Vector3(0.5, 0.0, 0.5))
	EventBus.ingredient_grabbed.emit(id, 1)
	assert_bool(await _until(func() -> bool: return _drops.size() == 6)).is_true()
	for session: Node in sessions:
		assert_array(_slots(session, id)).is_empty()
		for item: StringName in [SALT, PLATE]:
			var place: Vector3 = _item(session, item).resting_place()
			assert_float(place.distance_to(Vector3(0.5, 0.0, 0.5))).is_less(0.5)
	assert_vector(_item(sessions[0], SALT).resting_place()).is_not_equal(
		_item(sessions[0], PLATE).resting_place()
	)
	await _take(sessions, 2, SALT)


func test_it_loses_everything_for_any_reason() -> void:
	var sessions: Array[Node] = await _create_items(1)
	var reasons: Array[Callable] = [
		func(id: int) -> void: EventBus.ingredient_eliminated.emit(id, CaptureRules.MARINATED),
		EventBus.ingredient_escaped.emit,
		EventBus.player_left.emit,
	]
	for lose: Callable in reasons:
		await _take(sessions, 0, SALT)
		await _take(sessions, 0, PLATE)
		# Something happens to another one.
		lose.call(SessionLink.HOST_ID + 1)
		assert_int(_drops.size()).is_equal(0)
		lose.call(SessionLink.HOST_ID)
		assert_int(_drops.size()).is_equal(2)
		_drops.clear()
		await _wait_for_the_host()


## The fuse falls although it was in another slot: B3-D61 was already decided.
func test_a_knock_takes_what_is_in_the_hand_and_the_fuse() -> void:
	var sessions: Array[Node] = await _create_items(1)
	await _take(sessions, 0, SALT)
	await _take(sessions, 0, PLATE)
	EventBus.ingredient_knocked_down.emit(1)
	assert_array(_slots(sessions[0], 1)).is_equal([SALT])
	_items(sessions[0]).choose(1)
	await _take(sessions, 0, FUSE)
	_items(sessions[0]).choose(0)
	await _wait_for_the_host()
	EventBus.ingredient_knocked_down.emit(1)
	assert_array(_slots(sessions[0], 1)).is_empty()


func test_in_the_air_it_falls_to_what_is_below() -> void:
	var sessions: Array[Node] = await _create_items(1)
	await _take(sessions, 0, SALT)
	_bodies[1].teleport(Vector3(0.0, 1.3, 0.0))
	EventBus.ingredient_grabbed.emit(1, 1)
	assert_float(_item(sessions[0], SALT).resting_place().y).is_equal_approx(0.0, 0.01)


func test_where_nobody_can_reach_it_goes_back() -> void:
	var sessions: Array[Node] = await _create_items(2)
	await _take(sessions, 1, SALT)
	var number: int = _items(sessions[0]).board.find_carried(_id(sessions[1]), SALT)
	# Out of the level: there is nothing below.
	_items(sessions[0]).notify_item_dropped(number, _id(sessions[1]), Vector3(500.0, 0.0, 0.0))
	_items(sessions[0])._physics_process(GameConfig.balance.item_respawn_delay - 0.1)
	assert_float(_item(sessions[0], SALT).resting_place().x).is_equal(500.0)
	_items(sessions[0])._physics_process(0.2)
	await _wait_for_the_host()
	for session: Node in sessions:
		assert_vector(_item(session, SALT).resting_place()).is_equal(PLACES[SALT])
	# It has not been dropped by anybody.
	assert_int(_drops.size()).is_equal(1)


func test_on_the_floor_it_stays() -> void:
	var sessions: Array[Node] = await _create_items(1)
	_items(sessions[0]).notify_item_dropped(1, 1, Vector3(2.0, 0.0, 2.0))
	_items(sessions[0])._physics_process(GameConfig.balance.item_respawn_delay * 3.0)
	await _wait_for_the_host()
	assert_float(_item(sessions[0], SALT).resting_place().x).is_equal(2.0)


## A modified client.
func test_who_cannot_use_its_hands_changes_nothing() -> void:
	var sessions: Array[Node] = await _create_items(2)
	var body: PlayerBase = _bodies[_id(sessions[1])]
	await _take(sessions, 1, SALT)
	var starts: Array[Callable] = [
		func() -> void: body.is_disguised = true,
		func() -> void: body.can_move = false,
		func() -> void: body.captivity.be_carried(null),
	]
	var ends: Array[Callable] = [
		func() -> void: body.is_disguised = false,
		func() -> void: body.can_move = true,
		func() -> void: body.captivity.be_released(Vector3.ZERO),
	]
	for index: int in starts.size():
		starts[index].call()
		_items(sessions[1]).drop()
		_items(sessions[1]).choose(1)
		_items(sessions[1]).throw(Vector3.FORWARD, 1.0)
		await _wait_for_the_host()
		ends[index].call()
		assert_array(_slots(sessions[0], body.player_id)).is_equal([SALT])
		assert_int(_items(sessions[0]).board.pockets_of(body.player_id).active).is_equal(0)


func test_wrong_messages_change_nothing() -> void:
	var sessions: Array[Node] = await _create_items(2)
	await _take(sessions, 1, SALT)
	for slot: int in [-1, 2, 99]:
		_items(sessions[1]).choose(slot)
	for look: Vector3 in [Vector3.ZERO, Vector3(NAN, 0.0, 0.0), Vector3.INF]:
		_items(sessions[1]).throw(look, 1.0)
	_items(sessions[1]).throw(Vector3.FORWARD, NAN)
	await _wait_for_the_host()
	var link: ItemLink = _items(sessions[0])
	for number: int in [0, -1, 99]:
		link.notify_item_dropped(number, 1, Vector3.ONE)
		link.notify_item_thrown(number, 1, Vector3.ONE, Vector3.ONE)
	link.notify_item_dropped(1, 1, Vector3(NAN, 0.0, 0.0))
	link.notify_item_thrown(1, 1, Vector3.ONE, Vector3(INF, 0.0, 0.0))
	link.notify_slot(99, 0)
	assert_array(_slots(sessions[0], _id(sessions[1]))).is_equal([SALT])
	assert_array(_drops).is_empty()


func test_out_of_the_match_nobody_listens() -> void:
	var sessions: Array[Node] = await _create_items(1)
	var item: Item = _item(sessions[0], SALT)
	assert_bool(item.taken.has_connections() and item.struck.has_connections()).is_true()
	_items(sessions[0]).finish()
	assert_bool(item.taken.has_connections() or item.struck.has_connections()).is_false()
	_items(sessions[0]).drop()
	_items(sessions[0]).notify_item_dropped(1, 1, Vector3.ONE)
	EventBus.ingredient_grabbed.emit(1, 1)
	assert_array(_drops).is_empty()


## It carries more, and what is only for the ingredients is not for it.
func test_the_chef_has_its_own_slots_and_objects() -> void:
	var sessions: Array[Node] = await _create_items(2)
	var slots: Array[int] = []
	_cast[_id(sessions[1])] = GameConfig.CHEF
	for session: Node in sessions:
		var find_player: Callable = func(id: int) -> PlayerBase: return _bodies.get(id)
		_items(session).begin(_levels[session], find_player, _cast, [])
		slots.append(_items(session).board.pockets_of(_id(sessions[1])).size())
	assert_array(slots).is_equal([3, 3])
	assert_bool(_object_for(FUSE, true)).is_false()
	assert_bool(_object_for(FUSE, false)).is_true()
	assert_bool(_object_for(SALT, true)).is_true()


## In its machine the object is not even offered, but the host does not trust it.
func test_the_chef_cannot_take_a_fourth_object() -> void:
	_chef_index = 1
	var sessions: Array[Node] = await _create_items(2)
	for id: StringName in [SALT, PLATE, KNIFE]:
		await _take(sessions, 1, id)
	assert_bool(_item(sessions[1], BAND).interactable.is_available_to(_id(sessions[1]))).is_false()
	_press(sessions[1], _item(sessions[1], BAND).interactable)
	await _wait_for_the_host()
	assert_int(_carrier_of(sessions[0], BAND)).is_equal(0)
	assert_array(_slots(sessions[0], _id(sessions[1]))).contains_exactly_in_any_order(
		[SALT, PLATE, KNIFE]
	)


func _object_for(id: StringName, is_the_chef: bool) -> bool:
	var item: Item = auto_free(Item.create(1, ItemSpot.new(id, Transform3D.IDENTITY)))
	add_child(item)
	return item.interactable.is_for(is_the_chef)
