class_name TestHideoutLink
extends CaptureTestSuite
## The furniture that opens (GDD §7.5), between a chef, two ingredients and three machines.

const HIDEOUT: PackedScene = preload("res://gameplay/furniture/hideout.tscn")
const SIZE: Vector3 = Vector3(1.0, 0.7, 0.8)
## In front of the chef, that looks to -Z, with the ingredients in between.
const PLACE: Vector3 = Vector3(0.0, 0.1, -1.6)
const HIGH_PLACE: Vector3 = Vector3(0.6, 2.45, -1.6)
const CHEF_INDEX: int = 1

var _levels: Dictionary[Node, Node3D] = {}
## [is_open] of each time that a machine sees one move.
var _moves: Array[bool] = []
var _presses: int = 0


func before_test() -> void:
	super()
	_levels.clear()
	_moves.clear()
	EventBus.hideout_moved.connect(_note_move)


func after_test() -> void:
	EventBus.hideout_moved.disconnect(_note_move)
	super()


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
	assert_vector(body.global_position).is_equal(PLACE + Vector3.FORWARD * SIZE.z * 0.5)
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


## The way of the chef does not close on top of it.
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


## What the key says in each machine.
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


## Only in the machine of who sees from there, also if it is out of the match.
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


func _create_furniture(place: Vector3 = PLACE, size: Vector3 = SIZE, doors: int = 2) -> Array[Node]:
	var sessions: Array[Node] = await _create_match(CHEF_INDEX)
	for session: Node in sessions:
		var level: Node3D = auto_free(Node3D.new())
		add_child(level)
		_levels[session] = level
		var hideout: Hideout = HIDEOUT.instantiate()
		hideout.name = "Cupboard"
		hideout.size = size
		hideout.doors = doors
		hideout.position = place
		level.add_child(hideout)
		var find_player: Callable = func(id: int) -> PlayerBase: return _bodies.get(id)
		_services_of(session).interaction.begin(level, find_player)
		_hideouts(session).begin(level, find_player, _bodies.keys())
	await _wait_for_messages()
	return sessions


func _leave(sessions: Array[Node]) -> void:
	for session: Node in sessions:
		_services_of(session).finish()
		_levels[session].free()
		session.call("leave")
	for body: PlayerBase in _bodies.values():
		body.free()
	_bodies.clear()
	for post: StationPost in _posts:
		post.free()
	_posts.clear()


func _hide(sessions: Array[Node], index: int) -> void:
	await _use(sessions, index, true, 0)
	await _use(sessions, index, false, _id(sessions[index]))


## That player presses the key on it, and it ends like that in every machine.
func _use(sessions: Array[Node], index: int, is_open: bool, occupant: int) -> void:
	_press_on(sessions[index])
	assert_bool(await _until(_all_show.bind(sessions, is_open, occupant))).is_true()


func _press_on(session: Node) -> void:
	_presses += 1
	var object: Interactable = _hideout(session).interactable
	var middle: Vector3 = object.global_position + Vector3.UP * _hideout(session).size.y * 0.5
	_services_of(session).interaction.press(object, middle, _presses)


func _all_show(sessions: Array[Node], is_open: bool, occupant: int) -> bool:
	return sessions.all(
		func(session: Node) -> bool:
			var hideout: Hideout = _hideout(session)
			return hideout.is_open == is_open and hideout.occupant == occupant
	)


func _prompts(sessions: Array[Node]) -> Array[String]:
	var prompts: Array[String] = []
	for session: Node in sessions:
		prompts.append(_hideout(session).interactable.prompt.trim_prefix("INTERACT_HIDEOUT_"))
	return prompts


func _insides(sessions: Array[Node]) -> int:
	var count: int = 0
	for session: Node in sessions:
		count += _hideout(session).find_children("*", "HideoutInside", false, false).size()
	return count


func _hideout(session: Node) -> Hideout:
	return _levels[session].get_child(0) as Hideout


func _leaf(session: Node) -> HideoutLeaf:
	return _hideout(session).find_children("*", "HideoutLeaf", false, false)[0] as HideoutLeaf


func _hideouts(session: Node) -> HideoutLink:
	return _services_of(session).hideouts


func _services_of(session: Node) -> MatchServices:
	return session.get("services")


func _wait_for_messages() -> void:
	for _step: int in 6:
		await get_tree().process_frame
		await get_tree().physics_frame


func _note_move(is_open: bool, _place: Vector3) -> void:
	_moves.append(is_open)
