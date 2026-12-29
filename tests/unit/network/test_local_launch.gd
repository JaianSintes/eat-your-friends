class_name TestLocalLaunch
extends GdUnitTestSuite


func test_without_arguments_nothing_starts() -> void:
	assert_str(LocalLaunch.parse(["--no-steam"]).role).is_empty()


func test_role_and_port_are_read() -> void:
	var launch: LocalLaunch = LocalLaunch.parse(
		["--no-steam", "--local=join", "--local-port=5000", "--local-start=4"]
	)
	assert_str(launch.role).is_equal(LocalLaunch.JOIN)
	assert_int(launch.port).is_equal(5000)
	assert_int(launch.start_at).is_equal(4)
	assert_bool(launch.has_chef).is_true()


func test_a_match_can_be_asked_for_without_a_chef() -> void:
	assert_bool(LocalLaunch.parse(["--local=host", "--local-no-chef"]).has_chef).is_false()


func test_the_places_of_the_tasks_can_be_fixed() -> void:
	assert_int(LocalLaunch.parse(["--local=host", "--local-seed=105"]).task_seed).is_equal(105)
	assert_int(LocalLaunch.parse(["--local=host"]).task_seed).is_equal(0)


func test_the_size_of_the_ingredients_can_be_asked_for() -> void:
	assert_int(LocalLaunch.parse(["--local=host", "--local-size=50"]).ingredient_size).is_equal(50)
	assert_int(LocalLaunch.parse(["--local=host"]).ingredient_size).is_equal(0)


func test_values_that_are_not_valid_are_ignored() -> void:
	var launch: LocalLaunch = LocalLaunch.parse(["--local=other", "--local-port=abc"])
	assert_str(launch.role).is_empty()
	assert_int(launch.port).is_equal(LocalTransport.DEFAULT_PORT)
	assert_int(LocalLaunch.parse(["--local=host", "--local-seed=abc"]).task_seed).is_equal(0)


func test_a_release_build_has_no_local_transport() -> void:
	assert_bool(LocalTransport.is_allowed(false)).is_false()
	assert_bool(LocalTransport.is_allowed(true)).is_true()
