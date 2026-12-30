class_name ExitLink
extends Node
## Service of the exit (GDD §7.3): the host opens it with the last task, sees who crosses it and
## closes it. Everybody hears about it here.
##
## It lives with the session, like the other links: a message that arrives out of the match is
## ignored without errors.

## Gives the players of the session.
var get_players: Callable = func() -> PackedInt32Array: return PackedInt32Array()
## Who is free. It hears about the ones that escape.
var capture: CaptureLink
## Null out of a match.
var door: ExitDoor

## Only on the host.
var _rules: ExitRules
var _find_player: Callable = func(_player_id: int) -> PlayerBase: return null


func _ready() -> void:
	set_physics_process(false)


## Only on the host, and only once it is open.
func _physics_process(delta: float) -> void:
	if _rules.lets_out():
		for player: PlayerBase in door.find_crossing():
			if capture.rules != null and capture.rules.is_free(player.player_id):
				_tell_escaped(player.player_id)
	if _rules.advance(delta):
		_tell_closed()


## The level is ready.
func begin(level: Node, find_player: Callable) -> void:
	finish()
	_find_player = find_player
	for found: ExitDoor in level.find_children("*", "ExitDoor", true, false):
		door = found
	_rules = ExitRules.new() if multiplayer.is_server() else null


func finish() -> void:
	door = null
	_rules = null
	set_physics_process(false)


## Only the host knows it.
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
		set_physics_process(true)
		var players: PackedInt32Array = get_players.call()
		for player_id: int in players:
			notify_exit_opened.rpc_id(player_id, duration)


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


@rpc("authority", "call_local", "reliable")
func notify_ingredient_escaped(player_id: int) -> void:
	if door == null or not capture.mark(player_id, CaptureRules.Status.ESCAPED):
		return
	var ingredient: PlayerBase = _find_player.call(player_id)
	if ingredient != null:
		ingredient.captivity.be_out(Captivity.ESCAPED)
	EventBus.ingredient_escaped.emit(player_id)


func _tell_closed() -> void:
	print("[exit] closed")
	var players: PackedInt32Array = get_players.call()
	for player_id: int in players:
		notify_exit_closed.rpc_id(player_id)


## Before the rules know it: without anybody free, they eliminate the captured ones at once.
func _tell_escaped(ingredient_id: int) -> void:
	print("[exit] %d escapes" % ingredient_id)
	var players: PackedInt32Array = get_players.call()
	for player_id: int in players:
		notify_ingredient_escaped.rpc_id(player_id, ingredient_id)
	capture.rules.escape(ingredient_id)
