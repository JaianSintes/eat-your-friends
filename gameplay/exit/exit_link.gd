class_name ExitLink
extends Node
## Service of the doors to the street (GDD §7.3): the host opens the main one with the last task and
## the emergency one with a long fire, sees who crosses them and closes them. Everybody hears about
## it here.
##
## It lives with the session, like the other links: a message that arrives out of the match is
## ignored without errors.

## Gives the players of the session.
var get_players: Callable = func() -> PackedInt32Array: return PackedInt32Array()
## Who is free. It hears about the ones that escape.
var capture: CaptureLink
var fire: FireLink
## The main one. Null out of a match.
var door: ExitDoor
## Null out of a match, or if the level has none.
var emergency: ExitDoor

## Only on the host.
var _rules: ExitRules
var _emergency_rules: ExitRules
var _find_player: Callable = func(_player_id: int) -> PlayerBase: return null


func _ready() -> void:
	set_physics_process(false)


## Only on the host.
func _physics_process(delta: float) -> void:
	_follow_fire()
	if _rules.lets_out():
		let_out(door.find_crossing())
	if _emergency_rules.lets_out():
		let_out(emergency.find_crossing())
	if _rules.advance(delta):
		print("[exit] closed")
		for player_id: int in _everybody():
			notify_exit_closed.rpc_id(player_id)
	if _emergency_rules.advance(delta):
		print("[exit] the emergency one closes")
		for player_id: int in _everybody():
			notify_emergency_closed.rpc_id(player_id)


## The level is ready.
func begin(level: Node, find_player: Callable) -> void:
	finish()
	_find_player = find_player
	for found: ExitDoor in level.find_children("*", "ExitDoor", true, false):
		if found.id == ExitDoor.EMERGENCY:
			emergency = found
		else:
			door = found
	if multiplayer.is_server():
		_rules = ExitRules.new()
		_emergency_rules = ExitRules.new(true)
		set_physics_process(true)


func finish() -> void:
	door = null
	emergency = null
	_rules = null
	_emergency_rules = null
	set_physics_process(false)


## The main one. Only the host knows it.
func is_closed() -> bool:
	return _rules != null and _rules.status == ExitRules.Status.CLOSED


## In every machine, when the host says that a task is completed.
func show_task(task: StringName, count: int) -> void:
	if door == null:
		return
	door.light_up(TaskBoard.ALL.find(task))
	if _rules == null or count < TaskBoard.ALL.size():
		return
	var duration: float = GameConfig.balance.exit_open_duration
	if _rules.open(duration):
		print("[exit] open")
		for player_id: int in _everybody():
			notify_exit_opened.rpc_id(player_id, duration)


## Only on the host: the free ones among them escape.
func let_out(crossing: Array[PlayerBase]) -> void:
	for player: PlayerBase in crossing:
		if capture.rules != null and capture.rules.is_free(player.player_id):
			_tell_escaped(player.player_id)


@rpc("authority", "call_local", "reliable")
func notify_exit_opened(duration: float) -> void:
	if door == null:
		return
	# Not a number is never more.
	if not duration > 0.0:
		print("[exit] ignored the opening: its time is not valid")
		return
	door.open()
	EventBus.exit_opened.emit(duration)


@rpc("authority", "call_local", "reliable")
func notify_exit_closed() -> void:
	if door == null:
		return
	door.close()
	EventBus.exit_closed.emit()


## `seconds` is what is left, or 0 while the fire burns.
@rpc("authority", "call_local", "reliable")
func notify_emergency_opened(seconds: float) -> void:
	if emergency == null:
		return
	emergency.open()
	EventBus.emergency_exit_opened.emit(seconds)


@rpc("authority", "call_local", "reliable")
func notify_emergency_closed() -> void:
	if emergency == null:
		return
	emergency.close()
	EventBus.emergency_exit_closed.emit()


@rpc("authority", "call_local", "reliable")
func notify_ingredient_escaped(player_id: int) -> void:
	if door == null or not capture.mark(player_id, CaptureRules.Status.ESCAPED):
		return
	var ingredient: PlayerBase = _find_player.call(player_id)
	if ingredient != null:
		ingredient.captivity.be_out(Captivity.ESCAPED)
	EventBus.ingredient_escaped.emit(player_id)


## The emergency one is open while there is a long fire, and a bit more.
func _follow_fire() -> void:
	if emergency == null:
		return
	if fire.has_burnt_long():
		if _emergency_rules.open(INF):
			_tell_emergency_opened(0.0)
	elif _emergency_rules.close_in(GameConfig.balance.fire_exit_relock_delay):
		_tell_emergency_opened(GameConfig.balance.fire_exit_relock_delay)


func _tell_emergency_opened(seconds: float) -> void:
	print("[exit] the emergency one is open, for %.0f s" % seconds)
	for player_id: int in _everybody():
		notify_emergency_opened.rpc_id(player_id, seconds)


## Before the rules know it: without anybody free, they eliminate the captured ones at once.
func _tell_escaped(ingredient_id: int) -> void:
	print("[exit] %d escapes" % ingredient_id)
	for player_id: int in _everybody():
		notify_ingredient_escaped.rpc_id(player_id, ingredient_id)
	capture.rules.escape(ingredient_id)


func _everybody() -> PackedInt32Array:
	return get_players.call()
