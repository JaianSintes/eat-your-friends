class_name TestFootstepsNetwork
extends MovingAbilityTestSuite
## The steps that the machines of the others hear (GDD §9).

const STEPS: int = 130


## The first jump, in an even physics step and in an odd one: only one of them is sent.
func test_the_host_that_jumps_again_and_again_is_heard() -> void:
	await _check_jumps(0, 0)


func test_the_host_is_heard_with_the_other_steps_too() -> void:
	await _check_jumps(0, 1)


func test_a_client_that_jumps_again_and_again_is_heard() -> void:
	await _check_jumps(1, 0)


func test_a_client_is_heard_with_the_other_steps_too() -> void:
	await _check_jumps(1, 1)


## It touches the floor for one physics step each time, and not all of them are sent.
func _check_jumps(player: int, delay: int) -> void:
	var sessions: Array[Node] = await _create_pair(&"carrot", player, Vector3(5.0, 0.0, 0.0))
	var keys: PlayerIntent = (_body(sessions, player).input as FixedInput).keys
	keys.direction = Vector2(0.0, 1.0)
	keys.wants_sprint = true
	await _wait(30 + delay)
	var heard: Array[int] = [0, 0]
	for step: int in STEPS:
		# Asked for in the air, it jumps as soon as it lands.
		keys.wants_jump = step % 2 == 0
		await get_tree().physics_frame
		for index: int in sessions.size():
			var steps: Footsteps = _footsteps(sessions, index, player)
			if steps.radius > 0.0:
				heard[index] += 1
				steps.radius = 0.0
	assert_int(heard[player]).is_greater(1)
	assert_int(absi(heard[1 - player] - heard[player])).is_less_equal(1)


## The ones of that player, in one of the machines.
func _footsteps(sessions: Array[Node], machine: int, player: int) -> Footsteps:
	var body: PlayerBase = _bodies[sessions[machine]][_id(sessions[player])]
	return body.get_node("Footsteps")
