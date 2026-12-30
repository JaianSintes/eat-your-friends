class_name FinaleLink
extends Node
## Service of the end of a long match (GDD §3.2, §3.3 and §8.2): the last survivor, and the
## positions that only the chef gets.
##
## It lives with the session, like the other links: a message that arrives out of the match is
## ignored without errors.

## In every machine: only that ingredient is left, and it has those seconds to survive.
signal survivor_started(player_id: int, duration: float)
## Only in the machine of the last survivor: the chef has just got its position.
signal pulsed

const NOBODY: int = 0

## Gives the players of the session.
var get_players: Callable = func() -> PackedInt32Array: return PackedInt32Array()
var capture: CaptureLink
var exit: ExitLink
var fire: FireLink

## Only on the host.
var _rules: FinaleRules
## Empty out of a match.
var _characters: Dictionary[int, StringName] = {}
var _find_player: Callable = func(_player_id: int) -> PlayerBase: return null


func _ready() -> void:
	set_physics_process(false)


## Only on the host.
func _physics_process(delta: float) -> void:
	_rules.advance(delta, _in_play().size(), exit.is_closed())


## Everybody has loaded: the time starts to count.
func begin(find_player: Callable, characters: Dictionary[int, StringName]) -> void:
	finish()
	_find_player = find_player
	_characters = characters.duplicate()
	if multiplayer.is_server():
		_rules = FinaleRules.new(GameConfig.balance)
		_rules.survivor_started.connect(_tell_survivor)
		_rules.revealed.connect(_tell_places)
		_rules.survived.connect(_on_survived)
		set_physics_process(true)


func finish() -> void:
	_characters.clear()
	_rules = null
	set_physics_process(false)


@rpc("authority", "call_local", "reliable")
func notify_last_survivor(player_id: int, duration: float) -> void:
	if _characters.is_empty():
		return
	var is_ingredient: bool = _characters.get(player_id, GameConfig.CHEF) != GameConfig.CHEF
	# Not a number is never more.
	if not is_ingredient or not duration > 0.0:
		print("[match] ignored the last survivor %d: it is not valid" % player_id)
		return
	survivor_started.emit(player_id, duration)


## Only for the chef.
@rpc("authority", "call_local", "reliable")
func notify_places(places: PackedVector3Array) -> void:
	var are_valid: bool = Array(places).all(func(place: Vector3) -> bool: return place.is_finite())
	if _characters.is_empty():
		return
	if not are_valid or places.size() >= _characters.size():
		print("[match] ignored the positions: they are not valid")
		return
	EventBus.ingredients_revealed.emit(places)


## Only for the last survivor.
@rpc("authority", "call_local", "reliable")
func notify_pulse() -> void:
	if not _characters.is_empty():
		pulsed.emit()


func _in_play() -> Array[int]:
	return _characters.keys().filter(capture.rules.is_in_play)


func _tell_survivor() -> void:
	var survivor_id: int = _in_play()[0]
	print("[match] %d is the last survivor" % survivor_id)
	var players: PackedInt32Array = get_players.call()
	for player_id: int in players:
		notify_last_survivor.rpc_id(
			player_id, survivor_id, GameConfig.balance.last_survivor_duration
		)


func _tell_places() -> void:
	var players: PackedInt32Array = get_players.call()
	var chef_id: int = _find_chef()
	# With the alarm the chef gets nothing, and that ingredient does not hear its pulse.
	if not players.has(chef_id) or fire.is_alarm_on():
		return
	var in_play: Array[int] = _in_play()
	var places: PackedVector3Array = []
	for player_id: int in in_play:
		var player: PlayerBase = _find_player.call(player_id)
		if player != null:
			places.append(player.global_position)
	print("[match] the chef gets %d positions" % places.size())
	notify_places.rpc_id(chef_id, places)
	if in_play.size() == 1 and players.has(in_play[0]):
		notify_pulse.rpc_id(in_play[0])


func _on_survived() -> void:
	print("[match] %d has survived" % _in_play()[0])
	capture.rules.survive(_in_play()[0])


## The matches to test the network do not have one.
func _find_chef() -> int:
	for player_id: int in _characters:
		if _characters[player_id] == GameConfig.CHEF:
			return player_id
	return NOBODY
