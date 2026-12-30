class_name TestHideoutLink
extends HideoutTestSuite
## The furniture that opens (GDD §7.5): who opens it, who hides in it and who takes them out.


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
