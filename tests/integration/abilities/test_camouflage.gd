class_name TestCamouflage
extends MovingAbilityTestSuite
## Camouflage of the mushroom (GDD §4.3) between two machines.

const KITCHEN: PackedScene = preload("res://levels/kitchen/kitchen.tscn")
const FAR: Vector3 = Vector3(9.0, 0.0, 9.0)
const NAMES: Array[StringName] = [&"Rock", &"Crate", &"Pot", &"Bin"]
const SOON: int = 12

var _camouflage: AbilityData = GameConfig.abilities[&"camouflage"]


## Chosen with its keys, and remembered. The host and a client.
func test_everybody_sees_the_chosen_object() -> void:
	for user: int in 2:
		var sessions: Array[Node] = await _create_pair(&"mushroom", user, FAR)
		assert_array(_seen(sessions, user)).is_equal([&"", &""])
		await _use_and_wait(sessions, user)
		assert_array(_seen(sessions, user)).is_equal([&"Rock", &"Rock"])
		_keys(sessions, user).disguise = 3
		await _wait(SOON)
		# It counts for the next one.
		assert_array(_seen(sessions, user)).is_equal([&"Rock", &"Rock"])
		await _use_and_wait(sessions, user)
		assert_array(_seen(sessions, user)).is_equal([&"", &""])
		for _time: int in 2:
			_pass_time(sessions)
			await _use_and_wait(sessions, user)
			assert_array(_seen(sessions, user)).is_equal([&"Pot", &"Pot"])
			await _use_and_wait(sessions, user)
		await _close(sessions)


func test_moving_ends_it_and_then_the_cooldown_starts() -> void:
	var sessions: Array[Node] = await _create_pair(&"mushroom", 1, FAR)
	var id: int = _id(sessions[1])
	await _use_and_wait(sessions, 1)
	_pass_time(sessions)
	assert_float(_services(sessions[0]).abilities.cooldowns.left_of(id)).is_equal(0.0)
	assert_array(_ended).is_empty()
	_keys(sessions, 1).direction = Vector2.RIGHT
	await _wait(SOON)
	assert_array(_seen(sessions, 1)).is_equal([&"", &""])
	assert_array(_ended).has_size(2)
	assert_float(_place(sessions, 1).x).is_greater(0.2)
	for session: Node in sessions:
		assert_float(_services(session).abilities.cooldowns.left_of(id)).is_between(
			_camouflage.cooldown - 1.0, _camouflage.cooldown
		)


func test_the_jump_ends_it_too() -> void:
	var sessions: Array[Node] = await _create_pair(&"mushroom", 1, FAR)
	await _use_and_wait(sessions, 1)
	_keys(sessions, 1).wants_jump = true
	await _wait(SOON)
	assert_array(_seen(sessions, 1)).is_equal([&"", &""])


## Also with a key to walk held since before.
func test_the_jump_ends_it_while_another_key_is_held() -> void:
	var sessions: Array[Node] = await _create_pair(&"mushroom", 1, FAR)
	_keys(sessions, 1).direction = Vector2.RIGHT
	await _use_and_wait(sessions, 1)
	assert_array(_seen(sessions, 1)).is_equal([&"Rock", &"Rock"])
	_keys(sessions, 1).wants_jump = true
	await _wait(SOON)
	assert_array(_seen(sessions, 1)).is_equal([&"", &""])


## The steak of the other machine goes through it.
func test_a_push_ends_it() -> void:
	var sessions: Array[Node] = await _create_pair(&"steak", 0, Vector3.FORWARD * 1.5, &"mushroom")
	await _use_and_wait(sessions, 1)
	assert_array(_seen(sessions, 1)).is_equal([&"Rock", &"Rock"])
	_use(sessions[0])
	await _wait(SOON * 2)
	assert_array(_seen(sessions, 1)).is_equal([&"", &""])
	assert_float(_place(sessions, 1).z).is_less(-2.0)


## Who runs when it uses it stops there, until it presses again.
func test_the_keys_that_were_already_held_do_not_end_it() -> void:
	var sessions: Array[Node] = await _create_pair(&"mushroom", 1, FAR)
	_keys(sessions, 1).direction = Vector2.RIGHT
	await _wait(SOON)
	await _use_and_wait(sessions, 1)
	var place: Vector3 = _place(sessions, 1)
	await _wait(SOON)
	assert_array(_seen(sessions, 1)).is_equal([&"Rock", &"Rock"])
	assert_vector(_place(sessions, 1)).is_equal_approx(place, Vector3.ONE * 0.001)
	_keys(sessions, 1).direction = Vector2.ZERO
	await _wait(2)
	_keys(sessions, 1).direction = Vector2.RIGHT
	await _wait(SOON)
	assert_array(_seen(sessions, 1)).is_equal([&"", &""])


func test_in_the_air_it_is_refused_and_costs_nothing() -> void:
	var sessions: Array[Node] = await _create_pair(&"mushroom", 1, FAR)
	var failures: Array[int] = []
	_services(sessions[1]).abilities.failed.connect(func() -> void: failures.append(1))
	_keys(sessions, 1).wants_jump = true
	await _wait(15)
	await _use_and_wait(sessions, 1)
	assert_array(failures).has_size(1)
	assert_array(_seen(sessions, 1)).is_equal([&"", &""])
	await _wait(LATER)
	await _use_and_wait(sessions, 1)
	assert_array(_seen(sessions, 1)).is_equal([&"Rock", &"Rock"])


func test_it_only_looks_around() -> void:
	var sessions: Array[Node] = await _create_pair(&"mushroom", 1, FAR)
	var body: PlayerBase = _body(sessions, 1)
	_keys(sessions, 1).wants_flashlight = true
	await _wait(2)
	assert_bool(body.is_lit()).is_true()
	await _use_and_wait(sessions, 1)
	assert_bool(body.is_lit()).is_false()
	_keys(sessions, 1).wants_flashlight = true
	body.input.yaw = 1.0
	await _wait(SOON)
	assert_bool(body.is_lit()).is_false()
	assert_bool(body.can_use_objects()).is_false()
	assert_float(body.head().rotation.y).is_equal_approx(1.0, 0.001)
	assert_array(_seen(sessions, 1)).is_equal([&"Rock", &"Rock"])
	# A modified client says that it is on.
	var seen_by_host: PlayerBase = _bodies[sessions[0]][_id(sessions[1])]
	seen_by_host.set_lit(true)
	assert_bool(seen_by_host.is_lit()).is_false()
	await _use_and_wait(sessions, 1)
	assert_bool(body.can_use_objects()).is_true()


## The chef grabs it like anybody, and carries a mushroom.
func test_a_capture_ends_it() -> void:
	var sessions: Array[Node] = await _create_pair(&"mushroom", 1, FAR)
	await _use_and_wait(sessions, 1)
	assert_int(_body(sessions, 1).collision_layer).is_equal(CollisionLayers.INGREDIENTS)
	EventBus.ingredient_grabbed.emit(_id(sessions[1]), 1)
	for session: Node in sessions:
		var body: PlayerBase = _bodies[session][_id(sessions[1])]
		body.captivity.be_placed(Vector3.ZERO)
	assert_array(_seen(sessions, 1)).is_equal([&"", &""])


## Nobody hears about it: the match is over.
func test_the_end_of_the_match_ends_it() -> void:
	var sessions: Array[Node] = await _create_pair(&"mushroom", 1, FAR)
	await _use_and_wait(sessions, 1)
	for session: Node in sessions:
		_services(session).abilities.finish()
	assert_array(_seen(sessions, 1)).is_equal([&"", &""])
	assert_array(_ended).is_empty()


## A modified client that walks inside of its box.
func test_the_host_ends_it_if_it_moves_without_saying_it() -> void:
	var sessions: Array[Node] = await _create_pair(&"mushroom", 1, FAR)
	await _use_and_wait(sessions, 1)
	await _wait(70)
	for _step: int in 30:
		_body(sessions, 1).global_position.x += 0.05
		await _wait(1)
	assert_array(_seen(sessions, 1)).is_equal([&"", &""])


## The key of an honest client would take it off.
func test_who_is_disguised_cannot_ask_for_another_one() -> void:
	var sessions: Array[Node] = await _create_pair(&"mushroom", 1, FAR)
	await _use_and_wait(sessions, 1)
	_services(sessions[1]).abilities.request_ability.rpc_id(SessionLink.HOST_ID, 2)
	await _wait(SOON)
	assert_array(_seen(sessions, 1)).is_equal([&"Rock", &"Rock"])


func test_wrong_options_change_nothing() -> void:
	var sessions: Array[Node] = await _create_pair(&"mushroom", 1, FAR)
	for option: int in [-1, 4]:
		_services(sessions[1]).abilities.request_ability.rpc_id(SessionLink.HOST_ID, option)
		_services(sessions[1]).abilities.notify_ability_activated(_id(sessions[1]), option)
	await _wait(SOON)
	assert_array(_seen(sessions, 1)).is_equal([&"", &""])
	assert_float(_services(sessions[0]).abilities.cooldowns.left_of(_id(sessions[1]))).is_equal(0.0)


## The same model, or the same box, and the same size as the objects of the kitchen that look like
## them.
func test_the_disguises_are_like_the_objects_of_the_kitchen() -> void:
	var kitchen: Node3D = auto_free(KITCHEN.instantiate())
	var disguises: Node3D = auto_free(Camouflage.DISGUISES.instantiate())
	add_child(kitchen)
	var seen: Dictionary[StringName, bool] = {}
	for thing: Node in get_tree().get_nodes_in_group(&"disguise_lookalike"):
		var block: LevelBlock = thing
		var kind: StringName = str(block.name).rstrip("0123456789")
		seen[kind] = true
		var disguise: Node3D = disguises.get_node(str(kind))
		if not block.models.is_empty():
			assert_int(block.models.size()).is_equal(1)
			assert_str(disguise.scene_file_path).is_equal(block.models[0].resource_path)
			assert_vector(disguise.scale).is_equal_approx(block.size, Vector3.ONE * 0.001)
			assert_vector(disguise.position).is_equal(Vector3.ZERO)
			continue
		var box: BoxMesh = (disguise as MeshInstance3D).mesh
		assert_vector(box.size).is_equal_approx(block.size, Vector3.ONE * 0.001)
		assert_float(disguise.position.y).is_equal_approx(block.size.y * 0.5, 0.001)
		assert_that((box.material as StandardMaterial3D).albedo_color).is_equal(
			(block.material as StandardMaterial3D).albedo_color
		)
	assert_array(seen.keys()).contains_exactly_in_any_order(NAMES)


func _use_and_wait(sessions: Array[Node], user: int) -> void:
	_use(sessions[user])
	await _wait(SOON)


## Enough for the cooldown.
func _pass_time(sessions: Array[Node]) -> void:
	for session: Node in sessions:
		_services(session).abilities.cooldowns.advance(_camouflage.cooldown)


func _keys(sessions: Array[Node], user: int) -> PlayerIntent:
	return (_body(sessions, user).input as FixedInput).keys


## The object that each machine shows instead of that player, or empty.
func _seen(sessions: Array[Node], user: int) -> Array[StringName]:
	var seen: Array[StringName] = []
	for session: Node in sessions:
		var body: PlayerBase = _bodies[session][_id(sessions[user])]
		var shown: StringName = &""
		for disguise: Node3D in body.get_node("Disguises").get_children():
			if disguise.is_visible_in_tree():
				shown = disguise.name
		assert_bool(body.visual.is_shown()).is_equal(shown.is_empty())
		seen.append(shown)
	return seen
