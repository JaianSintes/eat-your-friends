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
