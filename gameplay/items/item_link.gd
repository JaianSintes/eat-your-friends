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
## Metres in front of its player where a dropped object falls.
const IN_FRONT: float = 0.5
## Metres between the objects that somebody loses at once.
const APART: float = 0.35
## Seconds. The start of a charge can arrive later than its throw is counted by its player.
const CHARGE_MARGIN: float = 0.25

## Gives the players of the session: who is connected but not accepted hears nothing.
var get_players: Callable = func() -> PackedInt32Array: return PackedInt32Array()
## Seconds. The tests give their own, so that they do not wait.
var clock: Callable = func() -> float: return Time.get_ticks_usec() / 1_000_000.0

## Empty out of a match.
var board: ItemBoard = ItemBoard.new()

## Only on the host: seconds until each object goes back, if nobody can reach it.
var _lost: Dictionary[int, float] = {}
var _charging_since: Dictionary[int, float] = {}


func _ready() -> void:
	EventBus.ingredient_grabbed.connect(_lose_all.unbind(1))
	EventBus.ingredient_eliminated.connect(_lose_all.unbind(1))
	EventBus.ingredient_escaped.connect(_lose_all)
	EventBus.ingredient_knocked_down.connect(_lose_the_active_one)
	EventBus.player_left.connect(_lose_all)
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	for number: int in _lost.keys():
		_lost[number] -= delta
		if _lost[number] <= 0.0:
			_tell_dropped(number, NOBODY, board.find(number).origin.origin)


## The level is ready. It has to be called before InteractionLink begins.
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
	for spot: ItemSpot in spots:
		var item: Item = Item.create(board.next_number(), spot)
		level.add_child(item)
		var number: int = board.add(item)
		item.interactable.can_use = board.can_take.bind(item)
		item.taken.connect(_on_taken.bind(number))
		item.struck.connect(_on_struck.bind(number))
	set_physics_process(multiplayer.is_server())


## The objects go away with their level.
func finish() -> void:
	for item: Item in board.items():
		if is_instance_valid(item):
			item.taken.disconnect(_on_taken)
			item.struck.disconnect(_on_struck)
	board = ItemBoard.new()
	_lost.clear()
	_charging_since.clear()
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
	_charging_since.erase(player.player_id)
	for id: int in _everybody():
		notify_slot.rpc_id(id, player.player_id, slot)


@rpc("any_peer", "call_local", "reliable")
func request_drop() -> void:
	var player: PlayerBase = _find_sender()
	var number: int = _find_in_hand(player)
	if number == Pockets.NOTHING:
		return
	var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, player.head().rotation.y) * IN_FRONT
	var ground: ItemGround = ItemGround.new(player.get_world_3d())
	var middle: Vector3 = player.sync.latest_place()
	middle.y += player.data.body_height_crouched * 0.5
	_tell_dropped(number, player.player_id, ground.find_landing(ground.find_room(middle, way)))


## Its player starts to hold the key: a throw cannot count more seconds than the ones since then.
@rpc("any_peer", "call_local", "reliable")
func request_charge() -> void:
	var player: PlayerBase = _find_sender()
	if player != null:
		_charging_since[player.player_id] = clock.call()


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
	var now: float = clock.call()
	var highest: float = now - _charging_since.get(id, now) + CHARGE_MARGIN
	_charging_since.erase(id)
	var band: int = board.find_carried(id, RUBBER_BAND)
	var has_band: bool = band != Pockets.NOTHING and band != number
	var balance: BalanceConfig = GameConfig.balance
	var distance: float = ThrowRules.distance_of(minf(seconds, highest), has_band, balance)
	var height: float = player.head().position.y
	var from: Vector3 = player.sync.latest_place() + Vector3.UP * height
	var velocity: Vector3 = ThrowRules.velocity_of(look.normalized(), distance, height, balance)
	print("[items] %d throws %s to %.1f m" % [id, board.find(number).id, distance])
	for player_id: int in _everybody():
		notify_item_thrown.rpc_id(player_id, number, id, from, velocity)


@rpc("authority", "call_local", "reliable")
func notify_slot(player_id: int, slot: int) -> void:
	board.choose(player_id, slot)


## `player_id` is who had it, or nobody if it goes back to its origin.
@rpc("authority", "call_local", "reliable")
func notify_item_dropped(number: int, player_id: int, place: Vector3) -> void:
	var item: Item = board.find(number)
	if item == null or not place.is_finite():
		return
	board.take_out(number)
	item.rest_at(place)
	_lost.erase(number)
	if multiplayer.is_server() and not place.is_equal_approx(item.origin.origin):
		if not ItemGround.new(item.get_world_3d()).can_be_reached(place):
			_lost[number] = GameConfig.balance.item_respawn_delay
	if player_id != NOBODY:
		EventBus.item_dropped.emit(item.id, player_id, place)


@rpc("authority", "call_local", "reliable")
func notify_item_thrown(number: int, player_id: int, from: Vector3, velocity: Vector3) -> void:
	var item: Item = board.find(number)
	if item == null or not from.is_finite() or not velocity.is_finite():
		return
	board.take_out(number)
	item.fly(from, velocity)
	item.carrier = board.find_player.call(player_id)


## Every machine hears it, in the same order.
func _on_taken(player_id: int, number: int) -> void:
	var item: Item = board.find(number)
	var place: Vector3 = item.resting_place()
	if board.give(number, player_id):
		_lost.erase(number)
		EventBus.item_picked_up.emit(item.id, player_id, place)


## Every machine sees it, but only the host tells it.
func _on_struck(place: Vector3, normal: Vector3, _player_id: int, number: int) -> void:
	if not multiplayer.is_server():
		return
	var item: Item = board.find(number)
	var thrower: int = item.carrier.player_id if is_instance_valid(item.carrier) else NOBODY
	var ground: ItemGround = ItemGround.new(item.get_world_3d())
	_tell_dropped(number, thrower, ground.find_landing(place + normal * Flight.RADIUS))


## They fall where the host last heard that this player was: its body can be in the arms of the
## chef already.
func _lose_all(player_id: int) -> void:
	var pockets: Pockets = board.pockets_of(player_id)
	if pockets != null:
		_lose(player_id, pockets.all())


## The fuse falls too, whatever its slot: B3-D61 says it.
func _lose_the_active_one(player_id: int) -> void:
	var pockets: Pockets = board.pockets_of(player_id)
	if pockets != null:
		var fuse: int = board.find_carried(player_id, TaskBoard.FUSE)
		_lose(
			player_id,
			pockets.all().filter(
				func(number: int) -> bool: return number in [pockets.in_hand(), fuse]
			)
		)


func _lose(player_id: int, numbers: Array[int]) -> void:
	var body: PlayerBase = board.find_player.call(player_id)
	if not multiplayer.is_server() or numbers.is_empty() or body == null:
		return
	_charging_since.erase(player_id)
	var ground: ItemGround = ItemGround.new(body.get_world_3d())
	var feet: Vector3 = body.sync.latest_place()
	for index: int in numbers.size():
		var place: Vector3 = feet
		if index > 0:
			var way: Vector3 = Vector3.BACK.rotated(Vector3.UP, TAU * index / numbers.size())
			var knees: Vector3 = feet + Vector3.UP * body.data.body_height_crouched * 0.5
			place = ground.find_room(knees, way * APART)
		_tell_dropped(numbers[index], player_id, ground.find_landing(place))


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
