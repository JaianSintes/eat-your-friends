class_name TestHideoutLink
extends HideoutTestSuite
## The furniture that opens (GDD §7.5): who opens it, who hides in it and who takes them out.


func test_the_chef_opens_and_closes_it() -> void:
	var sessions: Array[Node] = await _create_furniture()
	await _use(sessions, CHEF_INDEX, true, 0)
	assert_array(_moves).is_equal([true, true, true])
	await _use(sessions, CHEF_INDEX, false, 0)
	assert_array(_moves).has_size(6)


func test_an_ingredient_goes_in_and_closes_it() -> void:
	var sessions: Array[Node] = await _create_furniture()
	var body: PlayerBase = _bodies[_id(sessions[2])]
	await _hide(sessions, 2)
	assert_str(body.captivity.state_name()).is_equal(Captivity.HIDDEN)
	assert_bool(body.captivity.is_sheltered).is_true()
	assert_bool(body.visual.visible).is_false()
	assert_bool(body.is_crouched).is_true()
	assert_int(body.collision_layer).is_equal(0)
	assert_vector(body.global_position).is_equal(PLACE + Vector3.FORWARD * Hideout.EYES)
	# It is still in play, and nobody else has gone in.
	assert_bool(_service(sessions[0]).rules.is_free(body.player_id)).is_true()
	assert_bool(_bodies[_id(sessions[0])].captivity.is_active()).is_false()


## It is seen, and it stays there until somebody closes it.
func test_another_one_opens_it_with_somebody_inside() -> void:
	var sessions: Array[Node] = await _create_furniture()
	var body: PlayerBase = _bodies[_id(sessions[2])]
	await _hide(sessions, 2)
	await _use(sessions, 0, true, _id(sessions[2]))
	assert_bool(body.visual.visible).is_true()
	assert_bool(body.captivity.is_sheltered).is_false()
	assert_float(body.global_position.z).is_equal_approx(PLACE.z + Hideout.PEEK, 0.001)
	# There is no room for two.
	await _use(sessions, 0, false, _id(sessions[2]))
	assert_bool(body.visual.visible).is_false()
	assert_bool(_bodies[_id(sessions[0])].captivity.is_active()).is_false()


## The chef has to open it first.
func test_closed_it_protects_from_the_grab() -> void:
	var sessions: Array[Node] = await _create_furniture()
	var chef: Chef = _bodies[_id(sessions[CHEF_INDEX])]
	var prey: int = _id(sessions[2])
	_bodies[_id(sessions[0])].teleport(Vector3(20.0, 0.0, 0.0))
	await _hide(sessions, 2)
	for session: Node in sessions:
		assert_int(_service(session).find_prey(chef)).is_equal(CaptureLink.NOBODY)
	_ask(sessions[CHEF_INDEX], prey)
	await _wait_for_messages()
	assert_array(_grabs).is_empty()
	await _use(sessions, CHEF_INDEX, true, prey)
	assert_int(_service(sessions[CHEF_INDEX]).find_prey(chef)).is_equal(prey)
	_ask(sessions[CHEF_INDEX], prey)
	assert_bool(await _until(func() -> bool: return _grabs.size() == 3)).is_true()
	await _wait_for_messages()
	# It goes with the chef, and the piece is empty for the next one.
	assert_str(_bodies[prey].captivity.state_name()).is_equal(Captivity.CARRIED)
	assert_bool(_bodies[prey].visual.visible).is_true()
	assert_bool(_all_show(sessions, true, 0)).is_true()


func test_who_hides_comes_out_in_front_of_it() -> void:
	var sessions: Array[Node] = await _create_furniture()
	var body: PlayerBase = _bodies[_id(sessions[2])]
	await _hide(sessions, 2)
	_hideouts(sessions[2]).leave()
	assert_bool(await _until(_all_show.bind(sessions, true, 0))).is_true()
	assert_bool(body.captivity.is_active()).is_false()
	assert_bool(body.captivity.is_sheltered).is_false()
	assert_bool(body.visual.visible).is_true()
	assert_int(body.collision_layer).is_equal(CollisionLayers.INGREDIENTS)
	assert_float(body.global_position.z).is_greater(PLACE.z + body.data.body_radius)
	assert_str(body.interactor.note).is_empty()


## A modified client, or one whose message arrives late.
func test_who_does_not_hide_cannot_come_out() -> void:
	var sessions: Array[Node] = await _create_furniture()
	await _hide(sessions, 2)
	var place: Vector3 = _bodies[_id(sessions[0])].global_position
	for index: int in 2:
		_hideouts(sessions[index]).leave()
	await _wait_for_messages()
	assert_bool(_all_show(sessions, false, _id(sessions[2]))).is_true()
	assert_vector(_bodies[_id(sessions[0])].global_position).is_equal(place)


func test_who_is_out_of_the_match_leaves_it_empty() -> void:
	var sessions: Array[Node] = await _create_furniture()
	await _hide(sessions, 2)
	_service(sessions[0]).rules.forget(_id(sessions[2]))
	assert_bool(await _until(_all_show.bind(sessions, false, 0))).is_true()
	assert_str(_bodies[_id(sessions[2])].captivity.state_name()).is_equal(Captivity.ELIMINATED)


func test_who_does_not_fit_only_closes_it() -> void:
	var sessions: Array[Node] = await _create_furniture(PLACE, Vector3(1.0, 0.3, 0.8))
	await _use(sessions, 2, true, 0)
	await _use(sessions, 2, false, 0)


## The chef reaches it from the floor, and an ingredient has to climb.
func test_the_high_ones_are_only_for_who_climbs() -> void:
	var sessions: Array[Node] = await _create_furniture(HIGH_PLACE)
	var body: PlayerBase = _bodies[_id(sessions[0])]
	var object: Interactable = _hideout(sessions[0]).interactable
	for height: float in [0.0, 0.95]:
		body.teleport(Vector3(HIGH_PLACE.x, height, -1.0))
		body.sync.buffer.clear()
		await get_tree().physics_frame
		assert_bool(object.is_available_to(body.player_id)).is_equal(height > 0.0)
	assert_bool(object.is_available_to(_id(sessions[CHEF_INDEX]))).is_true()
	assert_bool(object.is_available_to(99)).is_false()


## The body of the chef hits the open door, and the one of the others goes through.
## The way of the chef does not close on top of it.
## What the key says in each machine.
## Only in the machine of who sees from there, also if it is out of the match.
func test_wrong_messages_and_the_end_change_nothing() -> void:
	var sessions: Array[Node] = await _create_furniture()
	var link: HideoutLink = _hideouts(sessions[0])
	for index: int in [-1, 1, 99]:
		link.notify_hideout(index, true, _id(sessions[2]))
	assert_array(_moves).is_empty()
	for session: Node in sessions:
		_hideouts(session).finish()
	link.notify_hideout(0, true, 0)
	link.leave()
	_press_on(sessions[0])
	await _wait_for_messages()
	assert_array(_moves).is_empty()
	assert_bool(_all_show(sessions, false, 0)).is_true()
