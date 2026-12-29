class_name TestHideoutLook
extends HideoutTestSuite
## The furniture that opens (GDD §7.5): who it stops, what it says and what is seen from inside.


func test_an_open_one_only_stops_the_chef() -> void:
	for doors: int in 3:
		var sessions: Array[Node] = await _create_furniture(PLACE, SIZE, doors)
		var chef: PlayerBase = _bodies[_id(sessions[CHEF_INDEX])]
		var ingredient: PlayerBase = _bodies[_id(sessions[0])]
		# From one side to the other, in front of the furniture.
		var side: Vector3 = PLACE + Vector3(-1.6, -0.09, 0.6)
		var way: Vector3 = Vector3.RIGHT * 3.2
		for is_open: bool in [false, true]:
			if is_open:
				await _use(sessions, CHEF_INDEX, true, 0)
				await _wait_for_messages()
			for body: PlayerBase in [chef, ingredient]:
				var is_stopped: bool = body.test_move(Transform3D(Basis.IDENTITY, side), way)
				assert_bool(is_stopped).is_equal(is_open and body == chef)
			for x: float in [-0.5, 0.0, 0.5]:
				var there: Vector3 = PLACE + Vector3(x, 0.0, 0.25)
				assert_bool(ingredient.probe.fits_at(there)).is_true()
		_leave(sessions)


func test_it_does_not_trap_the_chef() -> void:
	var sessions: Array[Node] = await _create_furniture(PLACE, SIZE, 0)
	var chef: PlayerBase = _bodies[_id(sessions[CHEF_INDEX])]
	chef.teleport(PLACE + Vector3(0.0, -0.1, 0.6))
	await _wait_for_messages()
	await _use(sessions, 0, true, 0)
	await _wait_for_messages()
	assert_bool(_leaf(sessions[0]).is_solid()).is_false()
	chef.teleport(Vector3.ZERO)
	await _wait_for_messages()
	assert_bool(_leaf(sessions[0]).is_solid()).is_true()
	# Its last messages can still be from inside.
	var inside: Vector3 = PLACE + Vector3(0.0, 0.0, 0.3)
	assert_bool(chef.probe.fits_at(inside)).is_true()
	for session: Node in sessions:
		(_leaf(session).find_children("*", "Gate", false, false)[0] as Gate)._physics_process(1.0)
	assert_bool(chef.probe.fits_at(inside)).is_false()


func test_the_prompt_says_what_the_key_does() -> void:
	var sessions: Array[Node] = await _create_furniture()
	assert_array(_prompts(sessions)).is_equal(["OPEN", "OPEN", "OPEN"])
	await _use(sessions, 0, true, 0)
	assert_array(_prompts(sessions)).is_equal(["ENTER", "CLOSE", "ENTER"])
	await _use(sessions, 2, false, _id(sessions[2]))
	assert_array(_prompts(sessions)).is_equal(["OPEN", "OPEN", "OPEN"])
	assert_str(_bodies[_id(sessions[2])].interactor.note).is_equal(Captivity.LEAVE_PROMPT)
	await _use(sessions, 0, true, _id(sessions[2]))
	assert_array(_prompts(sessions)).is_equal(["CLOSE", "CLOSE", "CLOSE"])


func test_from_inside_there_is_only_a_slit() -> void:
	var sessions: Array[Node] = await _create_furniture()
	var body: PlayerBase = _bodies[_id(sessions[2])]
	await _hide(sessions, 2)
	assert_int(_insides(sessions)).is_equal(0)
	body.set_watched(true)
	assert_int(_insides(sessions)).is_equal(3)
	await _use(sessions, 0, true, _id(sessions[2]))
	await get_tree().process_frame
	assert_int(_insides(sessions)).is_equal(0)
	await _use(sessions, 0, false, _id(sessions[2]))
	assert_int(_insides(sessions)).is_equal(3)
	body.set_watched(false)
	await get_tree().process_frame
	assert_int(_insides(sessions)).is_equal(0)


## The machine of somebody that has died: it goes from the eyes of one to the ones of another.
func test_the_furniture_is_not_drawn_from_inside() -> void:
	var sessions: Array[Node] = await _create_furniture()
	var hideout: Hideout = _hideout(sessions[0])
	hideout.furniture = auto_free(LevelBlock.new())
	add_child(hideout.furniture)
	var body: PlayerBase = _bodies[_id(sessions[2])]
	await _hide(sessions, 2)
	for is_watched: bool in [false, true, false]:
		body.set_watched(is_watched)
		assert_bool(hideout.furniture.visible).is_equal(not is_watched)
		assert_bool(_leaf(sessions[0]).visible).is_equal(not is_watched)
