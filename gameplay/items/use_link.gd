class_name UseLink
extends Node
## Service of what the players do with the object that they have in their hand (GDD §7.4). A
## player asks, and the host decides with who knows about that use.
##
## It lives with the session, like the other links: a message that arrives out of the match is
## ignored without errors.

## Gives the players of the session: who is connected but not accepted hears nothing.
var get_players: Callable = func() -> PackedInt32Array: return PackedInt32Array()
var items: ItemLink
## Who does each use, only on the host: with the player, the identifier of the object and where it
## looks. True if the object is spent.
var users: Dictionary[StringName, Callable] = {}


## The local player presses the key. `item` is what it has in its hand, or null.
func use(item: Item, look: Vector3) -> void:
	if item != null and not item.data.use.is_empty():
		request_use.rpc_id(SessionLink.HOST_ID, look)


@rpc("any_peer", "call_local", "reliable")
func request_use(look: Vector3) -> void:
	var player: PlayerBase = items.find_sender()
	var number: int = items.find_in_hand(player)
	if number == Pockets.NOTHING:
		return
	var item: Item = items.board.find(number)
	if not users.has(item.data.use) or not look.is_finite():
		print("[items] ignored the use of %s by %d" % [item.id, player.player_id])
		return
	if not users[item.data.use].call(player, item.id, look):
		return
	var players: PackedInt32Array = get_players.call()
	for id: int in players:
		notify_item_used_up.rpc_id(id, number)


@rpc("authority", "call_local", "reliable")
func notify_item_used_up(number: int) -> void:
	if items.board.find(number) != null:
		items.board.use_up(number)
