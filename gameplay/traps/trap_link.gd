class_name TrapLink
extends Node
## Service of the traps (GDD §7.6): the chef puts them, the host sees who steps on them, and who is
## in one gets out on its own or with help. To take one is like with any other object.
##
## It lives with the session, like the other links: a message that arrives out of the match is
## ignored without errors.

## Only on the host: what that player has thrown has made one go off.
signal disabled(player_id: int)

const NOBODY: int = 0
const NOT_THE_CHEF: StringName = &"not_the_chef"

## Gives the players of the session: who is connected but not accepted hears nothing.
var get_players: Callable = func() -> PackedInt32Array: return PackedInt32Array()
var items: ItemLink
var capture: CaptureLink
## How the local player gets out, or null if it is in none. It does not wait for the host.
var own_escape: EscapeSequence

## By the number of their object. Empty out of a match.
var _traps: Dictionary[int, Trap] = {}
var _is_chef: bool = false
var _find_player: Callable = func(_player_id: int) -> PlayerBase: return null
## Only on the host: of who is in one, and where each player was in the last step.
var _escapes: Dictionary[int, EscapeSequence] = {}
var _last_places: Dictionary[int, Vector3] = {}


func _ready() -> void:
	set_physics_process(false)
	# Every machine hears them, so there is no message to say that the trap is empty.
	EventBus.ingredient_grabbed.connect(forget.unbind(1))
	EventBus.ingredient_eliminated.connect(forget.unbind(1))


## Only on the host.
func _physics_process(_delta: float) -> void:
	for player_id: int in capture.players_in(CaptureRules.Status.FREE):
		var body: PlayerBase = _find_player.call(player_id)
		if body == null or body.captivity.is_active():
			_last_places.erase(player_id)
			continue
		var place: Vector3 = body.sync.latest_place()
		var last: Vector3 = _last_places.get(player_id, place)
		_last_places[player_id] = place
		for number: int in _armed():
			if TrapPlace.is_stepped_on(items.board.find(number).resting_place(), last, place):
				_tell_sprung(number, player_id)
				break


## The objects are in the level, and InteractionLink has not begun.
func begin(find_player: Callable, characters: Dictionary[int, StringName]) -> void:
	finish()
	_find_player = find_player
	_is_chef = characters.get(multiplayer.get_unique_id()) == GameConfig.CHEF
	for item: Item in items.board.items():
		item.struck.connect(_on_struck.bind(item).unbind(2))
		var trap: Trap = Trap.of(item)
		if trap == null:
			continue
		var number: int = items.board.items().find(item) + 1
		_traps[number] = trap
		trap.help.id = StringName(Trap.ID % number)
		trap.help.can_use = _can_help.bind(trap)
		trap.help.used.connect(_on_helped.bind(trap))
		item.interactable.can_use = _can_take.bind(item, trap)
		item.taken.connect(trap.close.unbind(1))
	set_physics_process(multiplayer.is_server() and not _traps.is_empty())


## The traps stay as they are, behind the results.
func finish() -> void:
	_traps.clear()
	_escapes.clear()
	_last_places.clear()
	own_escape = null
	set_physics_process(false)


## The chef has that player, or it is out of the match.
func forget(player_id: int) -> void:
	_escapes.erase(player_id)
	_last_places.erase(player_id)
	for trap: Trap in _traps.values():
		if trap.victim == player_id:
			trap.close()
	if player_id == multiplayer.get_unique_id():
		own_escape = null


## Whether the chef has put one that has not gone off.
func is_any_ready() -> bool:
	return not _armed().is_empty()


## Only on the host: that player uses the trap that it has in its hand. It is never spent.
func put(player: PlayerBase, _item: StringName, look: Vector3) -> bool:
	var where: Vector3 = TrapPlace.find(player, player.sync.latest_place(), atan2(-look.x, -look.z))
	var problem: StringName = NOT_THE_CHEF
	if player is Chef:
		problem = TrapPlace.find_problem(player, where)
	if not problem.is_empty():
		print("[traps] %d cannot put one there: %s" % [player.player_id, problem])
		return false
	var number: int = items.find_in_hand(player)
	print("[traps] %d is ready in %s" % [number, where])
	for id: int in _everybody():
		notify_trap_placed.rpc_id(id, number, where)
	return false


## The local player presses one of its keys to move.
func struggle(way: StringName) -> void:
	if own_escape != null and own_escape.press(way):
		request_struggle.rpc_id(SessionLink.HOST_ID, EscapeSequence.WAYS.find(way))


## `way` is its place in the sequence.
@rpc("any_peer", "call_local", "reliable")
func request_struggle(way: int) -> void:
	var player_id: int = multiplayer.get_remote_sender_id()
	# Somebody can have helped it in the meantime.
	if not _escapes.has(player_id) or way < 0 or way >= EscapeSequence.WAYS.size():
		return
	_escapes[player_id].press(EscapeSequence.WAYS[way])
	if _escapes[player_id].is_done():
		_tell_released(player_id)


@rpc("authority", "call_local", "reliable")
func notify_trap_placed(number: int, where: Vector3) -> void:
	if _traps.has(number) and where.is_finite() and items.board.put_back(number, where):
		_traps[number].arm(not _is_chef)


## `player_id` is who is in it, or NOBODY.
@rpc("authority", "call_local", "reliable")
func notify_trap_sprung(number: int, player_id: int) -> void:
	if not _traps.has(number):
		return
	var where: Vector3 = items.board.find(number).resting_place()
	var body: PlayerBase = _find_player.call(player_id)
	_traps[number].snap(NOBODY if body == null else player_id)
	if body != null:
		body.captivity.be_trapped(where)
		if body.is_local:
			own_escape = EscapeSequence.new(GameConfig.balance.trap_escape_sequences)
	EventBus.trap_sprung.emit(player_id, where)


@rpc("authority", "call_local", "reliable")
func notify_trap_released(player_id: int) -> void:
	var body: PlayerBase = _find_player.call(player_id)
	if _traps.is_empty() or body == null:
		return
	forget(player_id)
	body.captivity.be_freed()
	EventBus.trap_released.emit(player_id)


func _tell_sprung(number: int, player_id: int) -> void:
	print("[traps] %d goes off with %d" % [number, player_id])
	if player_id != NOBODY:
		_escapes[player_id] = EscapeSequence.new(GameConfig.balance.trap_escape_sequences)
	for id: int in _everybody():
		notify_trap_sprung.rpc_id(id, number, player_id)


func _tell_released(player_id: int) -> void:
	print("[traps] %d is free" % player_id)
	_escapes.erase(player_id)
	for id: int in _everybody():
		notify_trap_released.rpc_id(id, player_id)


func _armed() -> Array[int]:
	return _traps.keys().filter(
		func(number: int) -> bool: return _traps[number].status == Trap.Status.ARMED
	)


## Not from under who is in it.
func _can_take(player_id: int, item: Item, trap: Trap) -> bool:
	return trap.status != Trap.Status.HOLDING and items.board.can_take(player_id, item)


func _can_help(player_id: int, trap: Trap) -> bool:
	var is_free: bool = capture.status_of(player_id) == CaptureRules.Status.FREE
	return is_free and trap.status == Trap.Status.HOLDING and trap.victim != player_id


## Every machine hears it, but only the host tells it.
func _on_helped(_helper_id: int, trap: Trap) -> void:
	if _escapes.has(trap.victim):
		_tell_released(trap.victim)


## A thrown object has touched something there. Every machine sees it, but only the host tells it.
## ItemLink has heard it before, and already knows where it falls, if it has not broken.
func _on_struck(where: Vector3, item: Item) -> void:
	if not multiplayer.is_server():
		return
	var lands: Vector3 = item.resting_place() if item.status == Item.Status.PLACED else where
	for number: int in _armed():
		var trap: Vector3 = items.board.find(number).resting_place()
		if TrapPlace.is_near(trap, where) or TrapPlace.is_near(trap, lands):
			_tell_sprung(number, NOBODY)
			disabled.emit(item.thrower_id)


func _everybody() -> PackedInt32Array:
	return get_players.call()
