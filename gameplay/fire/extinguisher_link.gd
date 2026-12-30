class_name ExtinguisherLink
extends Node
## Service of the extinguisher (GDD §7.7): the chef puts the fire out with it, or knocks an
## ingredient down and empties it. To take it and to fill it are like using any other object.
##
## It lives with the session, like the other links: a message that arrives out of the match is
## ignored without errors.

const PUT_OUT: StringName = &"UI_HUD_PUT_OUT"
const SPRAY: StringName = &"UI_HUD_SPRAY"
const EMPTY: StringName = &"UI_HUD_CANNOT_SPRAY"
## What it points at, besides the identifier of an ingredient.
const NOTHING: int = 0
const THE_FIRE: int = -1
const NOT_SPRAYING: float = -1.0

## Gives the players of the session: who is connected but not accepted hears nothing.
var get_players: Callable = func() -> PackedInt32Array: return PackedInt32Array()
var items: ItemLink
var capture: CaptureLink
var fire: FireLink
var abilities: AbilityLink

## Null out of a match, or if the level has none.
var _item: Item
var _look: Extinguisher
var _station: ExtinguisherStation
var _find_player: Callable = func(_player_id: int) -> PlayerBase: return null
## Seconds that the chef has been putting the fire out, or NOT_SPRAYING.
var _elapsed: float = NOT_SPRAYING


func _ready() -> void:
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	_station.set_open(_look.is_empty and _item.status == Item.Status.CARRIED)
	if _elapsed == NOT_SPRAYING:
		return
	_elapsed += delta
	if not multiplayer.is_server():
		return
	if not _can_go_on():
		_tell_spraying(false)
	elif _elapsed >= GameConfig.balance.extinguisher_hold:
		fire.put_out()
		_tell_spraying(false)


## The objects are in the level, and InteractionLink has not begun.
func begin(find_player: Callable) -> void:
	finish()
	_find_player = find_player
	_station = ExtinguisherStation.find(get_tree())
	for item: Item in items.board.items():
		if item.id == ExtinguisherStation.ITEM:
			_item = item
	if _station == null or _item == null:
		return
	_look = Extinguisher.of(_item)
	_station.interactable.can_use = _can_fill
	_station.interactable.used.connect(_look.fill.unbind(1))
	set_physics_process(true)


func finish() -> void:
	if is_instance_valid(_look):
		_look.stop_foam()
	_item = null
	_look = null
	_station = null
	_elapsed = NOT_SPRAYING
	set_physics_process(false)


## Only on the host: the chef uses it, looking there. It is never spent.
func use(player: PlayerBase, _id: StringName, look: Vector3) -> bool:
	if _look == null or _look.is_empty or _elapsed != NOT_SPRAYING:
		return false
	var margin: float = GameConfig.balance.grab_latency_margin
	var from: Vector3 = player.sync.latest_place()
	var aim: int = _find_aim(player, from, atan2(-look.x, -look.z), margin)
	if aim == THE_FIRE:
		_tell_spraying(true)
	elif aim != NOTHING:
		_spray_at(player, aim)
	return false


## The local chef does not hold the key any more.
func let_go() -> void:
	request_stop_spraying.rpc_id(SessionLink.HOST_ID)


## What the key of the local player does now, or why it does nothing.
func hint(player: PlayerBase) -> StringName:
	if _look == null:
		return &""
	if _look.is_empty:
		return EMPTY
	var aim: int = _find_aim(player, player.global_position, player.input.yaw)
	if aim == THE_FIRE:
		return PUT_OUT
	var target: PlayerBase = null if aim == NOTHING else _find_player.call(aim)
	# It does not give away who looks like something else.
	var is_unseen: bool = target != null and (target.is_disguised or target.is_invisible)
	return &"" if target == null or is_unseen else SPRAY


## How much of the fire that player has put out, from 0 to 1, or less than 0.
func progress_of(player: PlayerBase) -> float:
	if _elapsed == NOT_SPRAYING or _item.carrier != player:
		return NOT_SPRAYING
	return minf(_elapsed / GameConfig.balance.extinguisher_hold, 1.0)


@rpc("any_peer", "call_local", "reliable")
func request_stop_spraying() -> void:
	if not multiplayer.is_server() or _elapsed == NOT_SPRAYING:
		return
	# If it has just dropped it, nobody carries it, and the next step stops it.
	var chef: PlayerBase = _item.carrier
	if chef != null and chef.player_id == multiplayer.get_remote_sender_id():
		_tell_spraying(false)


@rpc("authority", "call_local", "reliable")
func notify_spraying(is_spraying: bool) -> void:
	if _look == null:
		return
	_elapsed = 0.0 if is_spraying else NOT_SPRAYING
	if is_spraying:
		_look.start_foam()
		EventBus.extinguisher_used.emit(_item.global_position)
	else:
		_look.stop_foam()


## Against an ingredient.
@rpc("authority", "call_local", "reliable")
func notify_extinguisher_emptied() -> void:
	if _look != null:
		_look.burst()
		EventBus.extinguisher_used.emit(_item.global_position)


func _spray_at(chef: PlayerBase, player_id: int) -> void:
	var target: PlayerBase = _find_player.call(player_id)
	var way: Vector3 = target.sync.latest_place() - chef.sync.latest_place()
	way.y = 0.0
	if way.is_zero_approx():
		way = Vector3.FORWARD.rotated(Vector3.UP, chef.head().rotation.y)
	print("[fire] the extinguisher knocks %d down" % player_id)
	for id: int in _everybody():
		notify_extinguisher_emptied.rpc_id(id)
	abilities.knock_down(player_id, way.normalized())


func _tell_spraying(is_spraying: bool) -> void:
	print("[fire] the chef %s with the extinguisher" % ["starts" if is_spraying else "stops"])
	for id: int in _everybody():
		notify_spraying.rpc_id(id, is_spraying)


## The most centred of what it reaches: the fire, or the identifier of an ingredient.
func _find_aim(chef: PlayerBase, from: Vector3, yaw: float, margin: float = 0.0) -> int:
	var aim: int = NOTHING
	var smallest: float = INF
	if _reaches_the_fire(chef, from, yaw, margin):
		aim = THE_FIRE
		smallest = GrabRules.angle_to(from, yaw, fire.burning_stove().reached_place())
	for player_id: int in capture.players_in(CaptureRules.Status.FREE):
		var body: PlayerBase = _find_player.call(player_id)
		# Nor who hides in some furniture, nor who is in a trap.
		if body == null or body.captivity.is_active():
			continue
		var angle: float = GrabRules.angle_to(from, yaw, body.centre())
		var reach: float = GameConfig.balance.extinguisher_range
		if angle < smallest and _reaches(chef, from, yaw, body.centre(), margin, reach):
			aim = player_id
			smallest = angle
	return aim


func _reaches_the_fire(chef: PlayerBase, from: Vector3, yaw: float, margin: float) -> bool:
	var stove: Stove = fire.burning_stove()
	var reach: float = GameConfig.balance.extinguisher_fire_range
	return stove != null and _reaches(chef, from, yaw, stove.reached_place(), margin, reach)


func _reaches(
	chef: PlayerBase, from: Vector3, yaw: float, place: Vector3, margin: float, reach: float
) -> bool:
	var world: World3D = chef.get_world_3d()
	return GrabRules.find_reach_problem(world, from, yaw, place, margin, reach).is_empty()


## Only on the host: it still has it in its hand, in front of the fire.
func _can_go_on() -> bool:
	var chef: PlayerBase = _item.carrier
	if not is_instance_valid(chef) or not chef.can_use_objects():
		return false
	if items.board.find(items.board.pockets_of(chef.player_id).in_hand()) != _item:
		return false
	var margin: float = GameConfig.balance.grab_latency_margin
	return _reaches_the_fire(chef, chef.sync.latest_place(), chef.head().rotation.y, margin)


func _can_fill(player_id: int) -> bool:
	var number: int = items.board.find_carried(player_id, ExtinguisherStation.ITEM)
	return _look != null and _look.is_empty and number != Pockets.NOTHING


func _everybody() -> PackedInt32Array:
	return get_players.call()
