class_name ItemLink
extends Node
## Service of the objects that the players carry (GDD §7.4). To take one is to use it, so that
## goes through InteractionLink. For the rest, a player asks, and the host decides and tells
## everybody.
##
## It lives with the session, like the other links: a message that arrives out of the match is
## ignored without errors.

const NOBODY: int = 0
const NOT_PLAYING: StringName = &"not_playing"
const BUSY: StringName = &"busy"
const EMPTY_HAND: StringName = &"empty_hand"
const WRONG_SLOT: StringName = &"wrong_slot"
const WRONG_THROW: StringName = &"wrong_throw"
const RUBBER_BAND: StringName = &"rubber_band"

## Gives the players of the session: who is connected but not accepted hears nothing.
var get_players: Callable = func() -> PackedInt32Array: return PackedInt32Array()
## Empty out of a match.
var board: ItemBoard = ItemBoard.new()
## Only on the host.
var charges: ThrowCharges = ThrowCharges.new()

var _seed: int = 0
## Only on the host.
var _returns: ItemReturns = ItemReturns.new()
var _losses: ItemLosses = ItemLosses.new()


func _ready() -> void:
	_losses.lost.connect(_on_lost)
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	for number: int in _returns.advance(delta):
		var place: Vector3 = board.find_way_back(number)
		print("[items] %d goes back to %s" % [number, place])
		for id: int in _everybody():
			notify_item_returned.rpc_id(id, number, place)


## A match starts to load: the host has drawn that number.
func prepare(random_seed: int) -> void:
	_seed = random_seed


## The level is ready. It has to be called before InteractionLink begins. `spots` are the objects
## that are not drawn here.
func begin(
	level: Node,
	find_player: Callable,
	characters: Dictionary[int, StringName],
	spots: Array[ItemSpot]
) -> void:
	finish()
	board.find_player = find_player
	var balance: BalanceConfig = GameConfig.balance
	for player_id: int in characters:
		var is_chef: bool = characters[player_id] == GameConfig.CHEF
		var slots: int = balance.chef_item_slots if is_chef else balance.ingredient_item_slots
		board.add_player(player_id, slots)
	var places: ItemPlaces = ItemPlaces.new(level)
	board.find_places = places.of
	for spot: ItemSpot in spots + places.draw(_seed):
		var item: Item = Item.create(board.next_number(), spot)
		level.add_child(item)
		var number: int = board.add(item)
		item.interactable.can_use = board.can_take.bind(item)
		item.taken.connect(_on_taken.bind(number))
		item.struck.connect(_on_struck.bind(number))
		item.landed.connect(_on_landed.bind(item))
	for box: CondimentBox in CondimentBox.find_all(level):
		box.interactable.can_use = board.has_room
		box.interactable.used.connect(_on_box_used.bind(box.item))
	if multiplayer.is_server():
		_losses.board = board
		set_physics_process(true)


## The objects go away with their level.
func finish() -> void:
	for item: Item in board.items():
		if is_instance_valid(item):
			item.taken.disconnect(_on_taken)
			item.struck.disconnect(_on_struck)
			item.landed.disconnect(_on_landed)
	board = ItemBoard.new()
	_losses.board = null
	_returns.clear()
	charges.clear()
	set_physics_process(false)


func choose(slot: int) -> void:
	request_slot.rpc_id(SessionLink.HOST_ID, slot)


func drop() -> void:
	request_drop.rpc_id(SessionLink.HOST_ID)


func charge() -> void:
	request_charge.rpc_id(SessionLink.HOST_ID)


## `seconds` is for how long the key has been held.
func throw(look: Vector3, seconds: float) -> void:
	request_throw.rpc_id(SessionLink.HOST_ID, look, seconds)


@rpc("any_peer", "call_local", "reliable")
func request_slot(slot: int) -> void:
	var player: PlayerBase = _find_sender()
	if player == null:
		return
	if slot < 0 or slot >= board.pockets_of(player.player_id).size():
		_reject(player.player_id, WRONG_SLOT)
		return
	charges.cancel(player.player_id)
	for id: int in _everybody():
		notify_slot.rpc_id(id, player.player_id, slot)


@rpc("any_peer", "call_local", "reliable")
func request_drop() -> void:
	var player: PlayerBase = _find_sender()
	var number: int = _find_in_hand(player)
	if number == Pockets.NOTHING:
		return
	var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, player.head().rotation.y)
	way *= GameConfig.balance.item_drop_distance
	var ground: ItemGround = ItemGround.new(player.get_world_3d())
	var middle: Vector3 = player.sync.latest_place()
	middle.y += player.data.body_height_crouched * 0.5
	_tell_dropped(number, player.player_id, ground.find_landing(ground.find_room(middle, way)))


## Its player starts to hold the key: a throw cannot count more seconds than the ones since then.
@rpc("any_peer", "call_local", "reliable")
func request_charge() -> void:
	var player: PlayerBase = _find_sender()
	if player != null:
		charges.start(player.player_id)


@rpc("any_peer", "call_local", "reliable")
func request_throw(look: Vector3, seconds: float) -> void:
	var player: PlayerBase = _find_sender()
	var number: int = _find_in_hand(player)
	if number == Pockets.NOTHING:
		return
	var id: int = player.player_id
	if not look.is_finite() or look.is_zero_approx() or not is_finite(seconds):
		_reject(id, WRONG_THROW)
		return
	var charged: float = charges.finish(id, seconds)
	var band: int = board.find_carried(id, RUBBER_BAND)
	var has_band: bool = band != Pockets.NOTHING and band != number
	var balance: BalanceConfig = GameConfig.balance
	var distance: float = ThrowRules.distance_of(charged, has_band, balance)
	var height: float = player.head().position.y
	var from: Vector3 = player.sync.latest_place() + Vector3.UP * height
	var velocity: Vector3 = ThrowRules.velocity_of(look.normalized(), distance, height, balance)
	print("[items] %d throws %s to %.1f m" % [id, board.find(number).id, distance])
	for player_id: int in _everybody():
		notify_item_thrown.rpc_id(player_id, number, id, from, velocity)


@rpc("authority", "call_local", "reliable")
func notify_slot(player_id: int, slot: int) -> void:
	board.choose(player_id, slot)


## `player_id` is who had it.
@rpc("authority", "call_local", "reliable")
func notify_item_dropped(number: int, player_id: int, place: Vector3) -> void:
	var item: Item = board.find(number)
	if item == null or not place.is_finite():
		return
	board.take_out(number)
	item.rest_at(place)
	_returns.forget(number)
	if multiplayer.is_server():
		if not ItemGround.new(item.get_world_3d()).can_be_reached(place):
			_returns.wait(number, GameConfig.balance.item_respawn_delay)
	EventBus.item_dropped.emit(item.id, player_id, place)


## Nobody could reach it, or it was used up.
@rpc("authority", "call_local", "reliable")
func notify_item_returned(number: int, place: Vector3) -> void:
	if place.is_finite() and board.put_back(number, place):
		_returns.forget(number)


@rpc("authority", "call_local", "reliable")
func notify_item_thrown(number: int, player_id: int, from: Vector3, velocity: Vector3) -> void:
	var item: Item = board.find(number)
	if item == null or not from.is_finite() or not velocity.is_finite():
		return
	board.take_out(number)
	item.fly(from, velocity)
	item.carrier = board.find_player.call(player_id)


## `player_id` is who has thrown it, and `victim_id`, who it has hit, or nobody.
@rpc("authority", "call_local", "reliable")
func notify_item_broken(number: int, player_id: int, place: Vector3, victim_id: int) -> void:
	var item: Item = board.find(number)
	if item == null or not place.is_finite():
		return
	board.use_up(number)
	EventBus.item_broken.emit(item.id, player_id, place)
	if victim_id != NOBODY and item.data.does_stain():
		EventBus.player_stained.emit(victim_id, item.id)


## Every machine hears it, in the same order.
func _on_taken(player_id: int, number: int) -> void:
	var item: Item = board.find(number)
	var place: Vector3 = item.resting_place()
	if board.give(number, player_id):
		_returns.forget(number)
		EventBus.item_picked_up.emit(item.id, player_id, place)


## Every machine hears it, in the same order.
func _on_box_used(player_id: int, id: StringName) -> void:
	var number: int = board.refill(id, player_id)
	if number != Pockets.NOTHING:
		_returns.forget(number)
		EventBus.item_picked_up.emit(id, player_id, board.find(number).resting_place())


## Every machine sees it, but only the host tells it.
func _on_struck(place: Vector3, normal: Vector3, victim_id: int, number: int) -> void:
	if not multiplayer.is_server():
		return
	var item: Item = board.find(number)
	var thrower: int = item.carrier.player_id if is_instance_valid(item.carrier) else NOBODY
	# What stains is only spent on somebody.
	if item.data.does_break or (item.data.does_stain() and victim_id != NOBODY):
		print("[items] %s of %d breaks against %d" % [item.id, thrower, victim_id])
		for id: int in _everybody():
			notify_item_broken.rpc_id(id, number, thrower, place, victim_id)
		_returns.wait(number, GameConfig.balance.item_respawn_consumed_delay)
		return
	var ground: ItemGround = ItemGround.new(item.get_world_3d())
	_tell_dropped(number, thrower, ground.find_landing(place + normal * Flight.RADIUS))


## Each machine, when it sees it touch the floor.
func _on_landed(item: Item) -> void:
	EventBus.item_landed.emit(item.id, item.resting_place())


func _on_lost(number: int, player_id: int, place: Vector3) -> void:
	charges.cancel(player_id)
	_tell_dropped(number, player_id, place)


func _tell_dropped(number: int, player_id: int, place: Vector3) -> void:
	print("[items] %s of %d falls in %s" % [board.find(number).id, player_id, place])
	for id: int in _everybody():
		notify_item_dropped.rpc_id(id, number, player_id, place)


func _everybody() -> PackedInt32Array:
	return get_players.call()


## Only on the host: who asks, or null if it cannot use its hands now.
func _find_sender() -> PlayerBase:
	if not multiplayer.is_server():
		return null
	var player_id: int = multiplayer.get_remote_sender_id()
	var player: PlayerBase = board.find_player.call(player_id)
	if player == null or board.pockets_of(player_id) == null or not player.can_move:
		_reject(player_id, NOT_PLAYING)
		return null
	var is_down: bool = player.knockdown.is_active() or player.captivity.is_active()
	if is_down or not player.can_use_objects():
		_reject(player_id, BUSY)
		return null
	return player


func _find_in_hand(player: PlayerBase) -> int:
	if player == null:
		return Pockets.NOTHING
	var number: int = board.pockets_of(player.player_id).in_hand()
	if number == Pockets.NOTHING:
		_reject(player.player_id, EMPTY_HAND)
	return number


func _reject(player_id: int, reason: StringName) -> void:
	print("[items] ignored what %d asks: %s" % [player_id, reason])
