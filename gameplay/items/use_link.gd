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
## Goes first, with whatever object, like `users`: the chef cooks with it if it has where.
var cook: Callable
## And its hint: with the player and the identifier of the object.
var cook_hint: Callable
## What the key of the local player does now with each use, for the HUD: with the player. Empty if
## it would do nothing.
var hints: Dictionary[StringName, Callable] = {}


## The local player presses the key. `item` is what it has in its hand, or null.
func use(item: Item, look: Vector3) -> void:
	if item != null:
		request_use.rpc_id(SessionLink.HOST_ID, look)


## What the key does now with what that player has in its hand, or empty.
func find_hint(player: PlayerBase) -> StringName:
	var item: Item = items.board.find(player.item_keys.pockets.in_hand())
	var can_use: bool = player.can_use_objects() and not player.captivity.is_active()
	if item == null or not can_use or item.would_unmask(player):
		return &""
	var first: StringName = cook_hint.call(player, item.id)
	if not first.is_empty() or not hints.has(item.data.use):
		return first
	return hints[item.data.use].call(player)


@rpc("any_peer", "call_local", "reliable")
func request_use(look: Vector3) -> void:
	var player: PlayerBase = items.find_sender()
	var number: int = items.find_in_hand(player)
	if number == Pockets.NOTHING:
		return
	var item: Item = items.board.find(number)
	if item.would_unmask(player):
		return
	if look.is_finite() and cook.call(player, item.id, look):
		spend(number)
		return
	if not users.has(item.data.use) or not look.is_finite():
		print("[items] ignored the use of %s by %d" % [item.id, player.player_id])
		return
	if not users[item.data.use].call(player, item.id, look):
		return
	spend(number)


## Only on the host: that object is used up, and later it appears somewhere else.
func spend(number: int) -> void:
	if items.board.find(number).data.comes_back():
		items.returns.wait(number, GameConfig.balance.item_respawn_consumed_delay)
	var players: PackedInt32Array = get_players.call()
	for id: int in players:
		notify_item_used_up.rpc_id(id, number)


@rpc("authority", "call_local", "reliable")
func notify_item_used_up(number: int) -> void:
	if items.board.find(number) != null:
		items.board.use_up(number)
