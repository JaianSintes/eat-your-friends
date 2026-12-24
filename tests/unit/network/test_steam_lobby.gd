class_name TestSteamLobby
extends GdUnitTestSuite

const VERSION: String = "0.1.0"
const ID: int = 500

var _steam: FakeSteam
var _lobby: SteamLobby
var _opened: Array[bool] = []
var _found: Array[int] = []
var _failed: Array[StringName] = []


func before_test() -> void:
	_steam = auto_free(FakeSteam.new())
	_lobby = SteamLobby.new(_steam, VERSION)
	_opened.clear()
	_found.clear()
	_failed.clear()
	_lobby.opened.connect(func() -> void: _opened.append(true))
	_lobby.found.connect(func(host_id: int) -> void: _found.append(host_id))
	_lobby.failed.connect(func(reason: StringName) -> void: _failed.append(reason))


func test_a_new_lobby_says_the_game_and_the_version() -> void:
	_lobby.open()
	assert_array(_steam.opened).is_equal([5])
	assert_str(_lobby.code()).is_empty()
	_steam.lobby_entered.emit(ID, &"")
	_steam.lobby_created.emit(ID)
	assert_array(_opened).has_size(1)
	assert_str(_lobby.code()).is_equal(str(ID))
	assert_dict(_steam.data).is_equal(LobbyData.create(VERSION))
	assert_array(_steam.left).is_empty()


func test_steam_can_fail_to_create_it() -> void:
	_lobby.open()
	_steam.lobby_created.emit(0)
	assert_array(_failed).is_equal([SteamLobby.LOBBY_FAILED])
	assert_bool(_lobby.is_active()).is_false()


func test_a_code_leads_to_the_host() -> void:
	_steam.data = LobbyData.create(VERSION)
	_lobby.enter(str(ID))
	assert_array(_steam.entered).is_equal([ID])
	_steam.lobby_entered.emit(ID, &"")
	assert_array(_found).is_equal([FakeSteam.FRIEND])


func test_a_wrong_code_does_not_ask_steam() -> void:
	_lobby.enter("hello")
	assert_array(_failed).is_equal([LobbyData.LOBBY_NOT_FOUND])
	assert_array(_steam.entered).is_empty()
	assert_bool(_lobby.is_active()).is_false()


func test_steam_can_refuse_to_enter() -> void:
	_lobby.enter(str(ID))
	_steam.lobby_entered.emit(ID, JoinRules.SESSION_FULL)
	assert_array(_failed).is_equal([JoinRules.SESSION_FULL])
	assert_array(_steam.left).is_empty()


func test_another_version_leaves_the_lobby_without_connecting() -> void:
	_steam.data = LobbyData.create("9.9.9")
	_lobby.enter(str(ID))
	_steam.lobby_entered.emit(ID, &"")
	assert_array(_failed).is_equal([JoinRules.VERSION_MISMATCH])
	assert_array(_found).is_empty()
	assert_array(_steam.left).is_equal([ID])


func test_giving_up_while_it_is_created_leaves_it() -> void:
	_lobby.open()
	_lobby.leave()
	_steam.lobby_created.emit(ID)
	assert_array(_opened).is_empty()
	assert_array(_steam.left).is_equal([ID])


func test_giving_up_while_entering_leaves_it() -> void:
	_lobby.enter(str(ID))
	_lobby.leave()
	_steam.lobby_entered.emit(ID, &"")
	assert_array(_found).is_empty()
	assert_array(_steam.left).is_equal([ID])


func test_the_match_closes_the_lobby() -> void:
	_lobby.set_playing(true)
	assert_dict(_steam.joinable).is_empty()
	_lobby.open()
	_steam.lobby_created.emit(ID)
	_lobby.set_playing(true)
	assert_dict(_steam.joinable).is_equal({ID: false})
	assert_str(_steam.data[LobbyData.STATE]).is_equal(LobbyData.PLAYING)
	# Back in the lobby, others can enter again.
	_lobby.set_playing(false)
	assert_dict(_steam.joinable).is_equal({ID: true})
	assert_str(_steam.data[LobbyData.STATE]).is_equal(LobbyData.WAITING)
