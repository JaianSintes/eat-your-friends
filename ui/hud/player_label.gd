class_name PlayerLabel
extends RefCounted
## How a player of this match is called on the screen, also if it has left.

const CHARACTER_KEY: String = "CHARACTER_%s"


## Without a name, by its place in the match.
static func describe(player_id: int) -> String:
	var text: String = NetSession.ending.names.get(player_id, "")
	if not text.is_empty():
		return text
	var index: int = NetSession.ending.characters.keys().find(player_id)
	return String(TranslationServer.translate("UI_LOBBY_PLAYER")) % (index + 1)


static func character(player_id: int) -> String:
	var identifier: StringName = NetSession.ending.characters.get(player_id, &"")
	return TranslationServer.translate(CHARACTER_KEY % String(identifier).to_upper())
