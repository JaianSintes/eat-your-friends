class_name FakeSteam
extends "res://autoloads/steam_service.gd"
## Lobbies without Steam: it keeps what it is asked for, and the test sends the answers.

const FRIEND: int = 77

var opened: int = 0
var entered: Array[int] = []
var left: Array[int] = []
var locked: Array[int] = []
var data: Dictionary[String, String] = {}


func create_lobby(_max_members: int) -> void:
	opened += 1


func join_lobby(lobby_id: int) -> void:
	entered.append(lobby_id)


func leave_lobby(lobby_id: int) -> void:
	left.append(lobby_id)


func lock_lobby(lobby_id: int) -> void:
	locked.append(lobby_id)


func set_lobby_data(_lobby_id: int, key: String, value: String) -> void:
	data[key] = value


func lobby_data(_lobby_id: int, key: String) -> String:
	return data.get(key, "")


func lobby_owner(_lobby_id: int) -> int:
	return FRIEND
