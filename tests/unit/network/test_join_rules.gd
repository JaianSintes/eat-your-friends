class_name TestJoinRules
extends GdUnitTestSuite


func test_the_same_version_with_room_can_join() -> void:
	assert_str(JoinRules.find_rejection("0.1.0", "0.1.0", false, false)).is_empty()


func test_another_version_cannot_join() -> void:
	var reason: StringName = JoinRules.find_rejection("0.1.1", "0.1.0", true, true)
	assert_str(reason).is_equal(JoinRules.VERSION_MISMATCH)


func test_nobody_joins_a_match_in_progress() -> void:
	var reason: StringName = JoinRules.find_rejection("0.1.0", "0.1.0", true, false)
	assert_str(reason).is_equal(JoinRules.MATCH_IN_PROGRESS)


func test_nobody_joins_a_full_session() -> void:
	var reason: StringName = JoinRules.find_rejection("0.1.0", "0.1.0", false, true)
	assert_str(reason).is_equal(JoinRules.SESSION_FULL)


func test_four_players_are_needed() -> void:
	assert_bool(JoinRules.can_start(3, true, false)).is_false()
	assert_bool(JoinRules.can_start(4, true, false)).is_true()
	assert_bool(JoinRules.can_start(5, true, false)).is_true()


## Also when small matches are allowed.
func test_all_of_them_have_to_be_ready() -> void:
	for allows_small_matches: bool in [false, true]:
		assert_bool(JoinRules.can_start(4, false, allows_small_matches)).is_false()


func test_a_small_match_needs_somebody() -> void:
	assert_bool(JoinRules.can_start(0, true, true)).is_false()
	assert_bool(JoinRules.can_start(1, false, true)).is_true()
	assert_bool(JoinRules.can_start(3, false, true)).is_true()


func test_a_name_is_cleaned() -> void:
	assert_str(JoinRules.clean_name("  A\nna\t ")).is_equal("Ana")
	assert_int(JoinRules.clean_name("a".repeat(500)).length()).is_equal(JoinRules.MAX_NAME_LENGTH)
