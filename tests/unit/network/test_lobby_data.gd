class_name TestLobbyData
extends GdUnitTestSuite

const CODE: String = "109775240985728512"


func test_a_new_lobby_accepts_the_same_version() -> void:
	assert_str(LobbyData.find_rejection(LobbyData.create("0.1.0"), "0.1.0")).is_empty()


func test_another_version_is_rejected() -> void:
	var reason: StringName = LobbyData.find_rejection(LobbyData.create("0.1.0"), "0.2.0")
	assert_str(reason).is_equal(JoinRules.VERSION_MISMATCH)


func test_a_lobby_of_another_game_is_not_ours() -> void:
	var data: Dictionary[String, String] = LobbyData.create("0.1.0")
	data[LobbyData.GAME] = "another"
	assert_str(LobbyData.find_rejection(data, "0.1.0")).is_equal(LobbyData.LOBBY_NOT_FOUND)
	assert_str(LobbyData.find_rejection({}, "0.1.0")).is_equal(LobbyData.LOBBY_NOT_FOUND)


func test_a_lobby_that_plays_is_closed() -> void:
	var data: Dictionary[String, String] = LobbyData.create("0.1.0")
	data[LobbyData.STATE] = LobbyData.PLAYING
	assert_str(LobbyData.find_rejection(data, "0.1.0")).is_equal(JoinRules.MATCH_IN_PROGRESS)


func test_a_pasted_code_is_read() -> void:
	assert_int(LobbyData.parse_code(" %s\n" % CODE)).is_equal(CODE.to_int())


func test_what_is_not_a_code_gives_zero() -> void:
	for text: String in ["", "abc", "12a", "-5", "9".repeat(30), "1.5"]:
		assert_int(LobbyData.parse_code(text)).is_equal(0)


func test_the_invitation_is_read_from_the_command_line() -> void:
	var arguments: PackedStringArray = ["--windowed", LobbyData.INVITATION, CODE]
	assert_int(LobbyData.find_invitation(arguments)).is_equal(CODE.to_int())
	assert_int(LobbyData.find_invitation([LobbyData.INVITATION])).is_equal(0)
	assert_int(LobbyData.find_invitation([])).is_equal(0)
