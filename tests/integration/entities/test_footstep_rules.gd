class_name TestFootstepRules
extends FootstepTestSuite
## When there is a step, and as what it is heard. No way of moving is silent (GDD §9).


## To let go of the key again and again is not a way to be silent.
func test_short_stretches_make_steps_too() -> void:
	# Scene, sprinting, frames with the key and without it, and metres.
	var cases: Array[Array] = [
		[INGREDIENT, false, 20, 18, 6.0],
		# So short that most of it is not faster than walking.
		[INGREDIENT, true, 13, 18, 6.0],
		[CHEF, false, 13, 18, 12.0],
	]
	for case: Array in cases:
		var scene: PackedScene = case[0]
		var body: PlayerBase = _add(scene, Vector3.ZERO)
		_keys(body).wants_sprint = case[1]
		var pressed: int = case[2]
		var released: int = case[3]
		var frames: int = 0
		var steps: Footsteps = _steps(body)
		while frames < 150 and is_zero_approx(steps.radius):
			var is_pressed: bool = frames % (pressed + released) < pressed
			_keys(body).direction = AHEAD if is_pressed else Vector2.ZERO
			await get_tree().physics_frame
			frames += 1
		assert_float(steps.radius).is_equal(case[4])
		# The first stretch is shorter than a step.
		assert_int(frames).is_greater(pressed)


## A step that was partly walked standing is heard as such. The next one is already quiet.
func test_to_crouch_in_the_middle_of_a_step_does_not_make_it_quiet() -> void:
	var balance: BalanceConfig = GameConfig.balance
	for metres: float in [Footsteps.STRIDE * 0.9, Footsteps.STRIDE * 0.2]:
		var body: PlayerBase = _add(INGREDIENT, Vector3.ZERO, false)
		var walked: float = 0.0
		for expected: float in [balance.footstep_radius_walk, balance.footstep_radius_crouch]:
			_steps(body).radius = 0.0
			while is_zero_approx(_steps(body).radius):
				body.set_crouched(walked > metres)
				body.global_position.z -= DATA_SPEED / 60.0
				walked += DATA_SPEED / 60.0
				await get_tree().physics_frame
			assert_float(_steps(body).radius).is_equal(expected)


## It would be faster than crouched, and as quiet.
func test_to_tap_crouch_is_not_quiet() -> void:
	var body: PlayerBase = _add(CHEF, Vector3.ZERO)
	_keys(body).direction = AHEAD
	var heard: Array[float] = []
	for frame: int in 240:
		_keys(body).wants_crouch = frame % 16 < 10
		await get_tree().physics_frame
		if _steps(body).radius > 0.0:
			heard.append(_steps(body).radius)
			_steps(body).radius = 0.0
	assert_int(heard.size()).is_greater(5)
	assert_array(heard).not_contains([GameConfig.balance.chef_footstep_radius_crouch])


## Whoever puts it there. The posture of before does not count either.
func test_to_teleport_forgets_the_step() -> void:
	var body: PlayerBase = _add(INGREDIENT, Vector3.ZERO, false)
	for _step: int in 22:
		body.global_position.z -= DATA_SPEED / 60.0
		await get_tree().physics_frame
	assert_float(_steps(body).radius).is_equal(0.0)
	body.teleport(body.global_position + Vector3.RIGHT * 0.3)
	body.set_crouched(true)
	while is_zero_approx(_steps(body).radius):
		body.global_position.z -= DATA_SPEED / 60.0
		await get_tree().physics_frame
	assert_float(_steps(body).radius).is_equal(GameConfig.balance.footstep_radius_crouch)


func test_to_slow_down_at_the_last_moment_does_not_make_it_quiet() -> void:
	var body: PlayerBase = _add(INGREDIENT, Vector3.ZERO, false)
	var speed: float = body.data.sprint_speed
	var walked: float = 0.0
	# The second step, already at full speed.
	while walked < Footsteps.STRIDE * 2.5:
		if walked > Footsteps.STRIDE * 1.8:
			speed = body.data.walk_speed
		if walked < Footsteps.STRIDE * 1.5:
			_steps(body).radius = 0.0
		body.global_position.z -= speed / 60.0
		walked += speed / 60.0
		await get_tree().physics_frame
	assert_float(_steps(body).radius).is_equal(GameConfig.balance.footstep_radius_sprint)


## The air uses up no steps: the next one waits for the floor.
func test_a_step_is_taken_when_it_lands() -> void:
	var body: PlayerBase = _add(INGREDIENT, Vector3(0.0, 2.0, 0.0), false)
	for _step: int in 60:
		body.global_position.z -= DATA_SPEED / 60.0
		await get_tree().physics_frame
	assert_float(_steps(body).radius).is_equal(0.0)
	body.global_position.y = 0.0
	for _step: int in 3:
		body.global_position.z -= DATA_SPEED / 60.0
		await get_tree().physics_frame
	assert_float(_steps(body).radius).is_equal(GameConfig.balance.footstep_radius_walk)


## Neither the network nor a slow machine shows the instant when it touches the floor.
func test_who_goes_up_after_falling_has_landed() -> void:
	var body: PlayerBase = _add(INGREDIENT, Vector3(0.0, 1.0, 0.0), false)
	for frame: int in 80:
		body.global_position.z -= DATA_SPEED / 60.0
		# It goes down 0.6 m, and up again at the end.
		body.global_position.y += -0.01 if frame < 60 else 0.02
		assert_bool(body.probe.is_held_at(body.global_position)).is_false()
		await get_tree().physics_frame
		if frame == 59:
			assert_float(_steps(body).radius).is_equal(0.0)
	assert_float(_steps(body).radius).is_equal(GameConfig.balance.footstep_radius_walk)


## It sprints less than a step, rests, and goes on crouched.
func test_who_rests_starts_again() -> void:
	var body: PlayerBase = _add(INGREDIENT, Vector3.ZERO)
	_keys(body).direction = AHEAD
	_keys(body).wants_sprint = true
	while body.global_position.z > -Footsteps.STRIDE * 0.7:
		await get_tree().physics_frame
	_keys(body).direction = Vector2.ZERO
	await _wait(60)
	assert_float(_steps(body).radius).is_equal(0.0)
	_keys(body).wants_crouch = true
	_keys(body).direction = AHEAD
	while is_zero_approx(_steps(body).radius):
		await get_tree().physics_frame
	assert_float(_steps(body).radius).is_equal(GameConfig.balance.footstep_radius_crouch)


## With the longest stretch without a step, and the shortest rest that forgets it.
func test_to_rest_again_and_again_is_slower_than_to_crouch() -> void:
	for id: StringName in GameConfig.characters:
		var data: CharacterData = GameConfig.characters[id]
		var pace: float = (
			Footsteps.STRIDE / (Footsteps.STRIDE / GameConfig.fastest_speed() + Footsteps.REST)
		)
		assert_float(pace).is_less(data.crouch_speed)


func test_who_does_not_walk_makes_no_steps() -> void:
	var still: PlayerBase = _add(INGREDIENT, Vector3.ZERO)
	var lying: PlayerBase = _add(INGREDIENT, Vector3(5.0, 0.0, 0.0), false)
	lying.visual.set_lying(true)
	var flying: PlayerBase = _add(INGREDIENT, Vector3(10.0, 5.0, 0.0), false)
	var chef: PlayerBase = _add(CHEF, Vector3(15.0, 0.0, 0.0), false)
	var carried: PlayerBase = _add(INGREDIENT, Vector3(15.0, 0.0, 1.0), false)
	carried.captivity.be_carried(chef)
	var marinating: PlayerBase = _add(INGREDIENT, Vector3(20.0, 0.0, 0.0), false)
	marinating.captivity.be_placed(Vector3(20.0, 0.0, 0.0))
	for _step: int in 40:
		# The chef carries it in its arms, so on its own it would never touch the floor.
		carried.captivity.set_process(false)
		carried.global_position.y = 0.0
		for body: PlayerBase in [lying, flying, chef, carried, marinating]:
			body.global_position.z -= DATA_SPEED / 60.0
		await get_tree().physics_frame
	for body: PlayerBase in [still, lying, flying, carried, marinating]:
		assert_float(_steps(body).radius).is_equal(0.0)
	assert_float(_steps(chef).radius).is_greater(0.0)


func test_to_be_put_in_another_place_is_not_a_step() -> void:
	var body: PlayerBase = _add(INGREDIENT, Vector3.ZERO)
	await _wait(3)
	for side: float in [20.0, -20.0, 20.0]:
		body.teleport(Vector3(side, 0.0, 0.0))
		await _wait(3)
	assert_float(_steps(body).radius).is_equal(0.0)


## From the seat of a post to the floor, about a metre away. It has walked nothing yet.
func test_the_first_step_after_a_rescue_is_like_the_others() -> void:
	var balance: BalanceConfig = GameConfig.balance
	for is_local: bool in [true, false]:
		for is_crouched: bool in [true, false]:
			var body: PlayerBase = _add(INGREDIENT, Vector3.ZERO, is_local)
			body.captivity.be_placed(Vector3(0.0, 0.9, 0.0))
			await _wait(5)
			body.captivity.be_released(Vector3(0.0, 0.0, 1.15))
			await _wait(20)
			var walked: float = 0.0
			while is_zero_approx(_steps(body).radius):
				if is_local:
					_keys(body).wants_crouch = is_crouched
					_keys(body).direction = AHEAD
				else:
					body.set_crouched(is_crouched)
					body.global_position.z -= DATA_SPEED / 60.0
				await get_tree().physics_frame
				walked = 1.15 - body.global_position.z
			assert_float(_steps(body).radius).is_equal(
				balance.footstep_radius_crouch if is_crouched else balance.footstep_radius_walk
			)
			var stride: float = Footsteps.CROUCHED_STRIDE if is_crouched else Footsteps.STRIDE
			assert_float(walked).is_greater(stride * 0.8)


## The host has put it back, and here it only jumps.
func test_a_correction_of_another_player_is_not_a_step() -> void:
	var body: PlayerBase = _add(INGREDIENT, Vector3.ZERO, false)
	await _wait(3)
	for side: float in [0.8, 0.0, 0.8, 0.0]:
		body.global_position.x = side
		await _wait(3)
	assert_float(_steps(body).radius).is_equal(0.0)
