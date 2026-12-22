class_name LobbyData
extends RefCounted
## What a lobby of Steam says about itself, and the code that players share (TECH_SPEC §7.2).

const GAME: String = "game"
const VERSION: String = "version"
const STATE: String = "state"
## The AppID 480 is shared by every developer: this tells our lobbies from the others.
const GAME_ID: String = "eat_your_friends"
const WAITING: String = "lobby"
const PLAYING: String = "match"
const LOBBY_NOT_FOUND: StringName = &"lobby_not_found"
const INVITATION: String = "+connect_lobby"
## An ID of Steam has 18 digits. More could overflow a 64-bit integer.
const MAX_DIGITS: int = 18


static func create(version: String) -> Dictionary[String, String]:
	return {GAME: GAME_ID, VERSION: version, STATE: WAITING}


## Why this lobby is not for us, or empty if it is.
static func find_rejection(data: Dictionary[String, String], own_version: String) -> StringName:
	if data.get(GAME, "") != GAME_ID:
		return LOBBY_NOT_FOUND
	var is_playing: bool = data.get(STATE, "") != WAITING
	var version: String = data.get(VERSION, "")
	return JoinRules.find_rejection(version, own_version, is_playing, false)


## The ID of the lobby, or 0 if the text is not a code.
static func parse_code(text: String) -> int:
	var code: String = text.strip_edges()
	if code.length() > MAX_DIGITS or not code.is_valid_int():
		return 0
	return maxi(code.to_int(), 0)


## Steam opens the game with the lobby when an invitation is accepted with the game closed.
static func find_invitation(arguments: PackedStringArray) -> int:
	var index: int = arguments.find(INVITATION)
	return parse_code(arguments[index + 1]) if index >= 0 and index + 1 < arguments.size() else 0
