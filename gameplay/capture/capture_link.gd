class_name CaptureLink
extends Node
## Service that lets the chef catch the ingredients (GDD §5.2 and §6). The machine of the chef
## asks, and the host decides and tells everybody.
##
## It lives with the session, like the other links: a message that arrives out of the match is
## ignored without errors.

const NOBODY: int = 0
const NOT_PLAYING: StringName = &"not_playing"
const NOT_THE_CHEF: StringName = &"not_the_chef"
const CARRYING: StringName = &"carrying"
const WAITING: StringName = &"waiting"
const NOBODY_THERE: StringName = &"nobody_there"

## Gives the players of the session: who is connected but not accepted hears nothing.
var get_players: Callable = func() -> PackedInt32Array: return PackedInt32Array()
## Seconds. The tests give their own, so that they do not wait.
var clock: Callable = func() -> float: return Time.get_ticks_usec() / 1_000_000.0

## Gives the PlayerBase of a player, or null.
var _find_player: Callable
## Ingredients that nobody has captured, as this machine knows them.
var _free: Array[int] = []
## Only on the host, and only during a match.
var _rules: CaptureRules
## Only on the host: until then, the chef recovers from a miss.
var _waits_until: float = 0.0


## The match is ready, with the character of each player.
func begin(find_player: Callable, characters: Dictionary[int, StringName]) -> void:
	finish()
	_find_player = find_player
	var limits: Dictionary[int, int] = {}
	for player_id: int in characters:
		if characters[player_id] != GameConfig.CHEF:
			_free.append(player_id)
			limits[player_id] = GameConfig.characters[characters[player_id]].captures_to_eliminate
	if multiplayer.is_server():
		_rules = CaptureRules.new(GameConfig.balance.marinate_duration, limits)
		_rules.grabbed.connect(_tell_grabbed)
		_rules.eliminated.connect(_tell_eliminated)


func finish() -> void:
	_free.clear()
	_rules = null
	_waits_until = 0.0


## That player has left the session.
func forget(player_id: int) -> void:
	_free.erase(player_id)
	if _rules != null:
		_rules.forget(player_id)


## The local chef presses the key. It chooses with what it sees, and the host checks it.
func press(chef: Chef) -> void:
	var candidates: Array[PlayerBase] = []
	for player_id: int in _free:
		var player: PlayerBase = _find_player.call(player_id)
		if player != null:
			candidates.append(player)
	var yaw: float = chef.input.yaw
	var target: PlayerBase = GrabRules.find_target(chef.global_position, yaw, candidates)
	request_grab.rpc_id(SessionLink.HOST_ID, NOBODY if target == null else target.player_id, yaw)


## `target_id` is NOBODY if the chef reaches nobody: that is a miss too.
@rpc("any_peer", "call_local", "reliable")
func request_grab(target_id: int, yaw: float) -> void:
	if not multiplayer.is_server():
		return
	var player_id: int = multiplayer.get_remote_sender_id()
	var chef: PlayerBase = _find_player.call(player_id) if _rules != null else null
	var rejection: StringName = _find_rejection(chef)
	if not rejection.is_empty():
		print("[capture] ignored the grab of %d: %s" % [player_id, rejection])
		return
	var problem: StringName = _find_miss(chef, target_id, yaw)
	if problem.is_empty():
		_rules.grab(target_id)
		return
	_waits_until = _now() + GameConfig.balance.grab_miss_cooldown
	print("[capture] %d misses: %s" % [player_id, problem])


@rpc("authority", "call_local", "reliable")
func notify_ingredient_grabbed(player_id: int, captures: int) -> void:
	_free.erase(player_id)
	EventBus.ingredient_grabbed.emit(player_id, captures)


@rpc("authority", "call_local", "reliable")
func notify_ingredient_eliminated(player_id: int, reason: StringName) -> void:
	_free.erase(player_id)
	EventBus.ingredient_eliminated.emit(player_id, reason)


## Why that player cannot even try. Nothing changes then.
func _find_rejection(player: PlayerBase) -> StringName:
	# Nobody plays until everybody has loaded.
	if player == null or not player.can_move:
		return NOT_PLAYING
	if not player is Chef:
		return NOT_THE_CHEF
	if _rules.carried() != NOBODY:
		return CARRYING
	return WAITING if _now() < _waits_until else &""


func _find_miss(chef: PlayerBase, target_id: int, yaw: float) -> StringName:
	var target: PlayerBase = _find_player.call(target_id) if _rules.is_free(target_id) else null
	if target == null:
		return NOBODY_THERE
	# The chef is shown a bit in the past, but its last place is already known. The target is
	# used as shown: the chef saw it even later.
	var place: Vector3 = chef.sync.latest_place()
	return GrabRules.find_problem(place, yaw, target, GameConfig.balance.grab_latency_margin)


func _tell_grabbed(ingredient_id: int, captures: int) -> void:
	print("[capture] %d is grabbed, capture %d" % [ingredient_id, captures])
	var players: PackedInt32Array = get_players.call()
	for player_id: int in players:
		notify_ingredient_grabbed.rpc_id(player_id, ingredient_id, captures)


func _tell_eliminated(ingredient_id: int, reason: StringName) -> void:
	print("[capture] %d is eliminated: %s" % [ingredient_id, reason])
	var players: PackedInt32Array = get_players.call()
	for player_id: int in players:
		notify_ingredient_eliminated.rpc_id(player_id, ingredient_id, reason)


func _now() -> float:
	return clock.call()
