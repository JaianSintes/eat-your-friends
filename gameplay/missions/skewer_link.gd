class_name SkewerLink
extends Node
## Service of the skewer that the veteran asks for (GDD §7.9): with it in the hand and one of its
## pieces in the other slot, the key puts the piece on it. The host decides.
##
## It lives with the session, like the other links.

const PIERCE: StringName = &"UI_HUD_PIERCE"
const NO_PIECE: StringName = &"UI_HUD_CANNOT_PIERCE"

## Gives the players of the session: who is connected but not accepted hears nothing.
var get_players: Callable = func() -> PackedInt32Array: return PackedInt32Array()
var items: ItemLink
var uses: UseLink
var missions: MissionLink


## Only on the host: the skewer is in its hand. It is never spent like this.
func pierce(player: PlayerBase, _item: StringName, _look: Vector3) -> bool:
	var piece: int = _find_piece(player.player_id)
	if piece == Pockets.NOTHING:
		return false
	var id: StringName = items.board.find(piece).id
	uses.spend(piece)
	var players: PackedInt32Array = get_players.call()
	for to_id: int in players:
		notify_pierced.rpc_id(to_id, items.find_in_hand(player), id)
	return false


## What the key of the local player does now, or why it does nothing.
func hint(player: PlayerBase) -> StringName:
	if _find_piece(player.player_id) != Pockets.NOTHING:
		return PIERCE
	return &"" if missing_pieces(player.player_id).is_empty() else NO_PIECE


## What its mission asks for, and the skewer that it carries does not have.
func missing_pieces(player_id: int) -> Array[StringName]:
	var mission: Mission = missions.mission_of(player_id)
	if mission == null or mission.id != MissionRules.BRING_SKEWER:
		return []
	var number: int = items.board.find_carried(player_id, Skewer.ID)
	var skewer: Skewer = Skewer.of(items.board.find(number))
	return mission.asked if skewer == null else skewer.missing(mission.asked)


@rpc("authority", "call_local", "reliable")
func notify_pierced(number: int, piece: StringName) -> void:
	var skewer: Skewer = Skewer.of(items.board.find(number))
	if skewer != null:
		skewer.pierce(piece)


## The number of a piece that it carries and its skewer needs, or Pockets.NOTHING.
func _find_piece(player_id: int) -> int:
	var missing: Array[StringName] = missing_pieces(player_id)
	for number: int in items.board.pockets_of(player_id).all():
		if missing.has(items.board.find(number).id):
			return number
	return Pockets.NOTHING
