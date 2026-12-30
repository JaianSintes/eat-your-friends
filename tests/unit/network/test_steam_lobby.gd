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


func test_a_code_leads_to_the_host() -> void:
	_steam.data = LobbyData.create(VERSION)
	_lobby.enter(str(ID))
	assert_array(_steam.entered).is_equal([ID])
	_steam.lobby_entered.emit(ID, &"")
	assert_array(_found).is_equal([FakeSteam.FRIEND])
