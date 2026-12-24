class_name FakeSteam
extends "res://autoloads/steam_service.gd"
## Lobbies without Steam: it keeps what it is asked for, and the test sends the answers.

const FRIEND: int = 77

## Places of each lobby.
var opened: Array[int] = []
var entered: Array[int] = []
var left: Array[int] = []
var joinable: Dictionary[int, bool] = {}
var data: Dictionary[String, String] = {}


func create_lobby(max_members: int) -> void:
	opened.append(max_members)


func join_lobby(lobby_id: int) -> void:
	entered.append(lobby_id)


func leave_lobby(lobby_id: int) -> void:
	left.append(lobby_id)


func set_lobby_joinable(lobby_id: int, is_joinable: bool) -> void:
	joinable[lobby_id] = is_joinable


func set_lobby_data(_lobby_id: int, key: String, value: String) -> void:
	data[key] = value


func lobby_data(_lobby_id: int, key: String) -> String:
	return data.get(key, "")


func lobby_owner(_lobby_id: int) -> int:
	return FRIEND
