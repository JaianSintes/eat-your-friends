class_name MatchEnd
extends Node
## The end of the match (GDD §3.3 and §8.4). The host sees that nobody is left in play, waits for
## the last bite of the chef, tells the results and, after a while, takes everybody back to the
## lobby.
##
## It lives with the session, like the other links.

## Everybody is in the lobby again, in the same session.
signal returned

const CHEF_LEFT: StringName = &"chef_left"

## Gives the players of the session.
var get_players: Callable = func() -> PackedInt32Array: return PackedInt32Array()
## Seconds with the results on the screen.
var results_duration: float = 0.0
## Character and name of who started the match, also if it has left. Until the next match.
var characters: Dictionary[int, StringName] = {}
var names: Dictionary[int, String] = {}

## Only on the host, while the match is being played.
var _rules: CaptureRules
## Only on the host, with the results on the screen.
var _is_over: bool = false
var _remaining: float = 0.0


func _ready() -> void:
	results_duration = GameConfig.balance.results_duration
	set_physics_process(false)


## Only on the host. Whoever was eliminated in this step has already been told.
func _physics_process(delta: float) -> void:
	if _is_over:
		_remaining -= delta
		if _remaining <= 0.0:
			return_to_lobby()
	elif _rules.is_anybody_in_play():
		if _has_chef_left():
			print("[match] interrupted: the chef has left")
			_show_results()
			_tell_aborted(CHEF_LEFT)
	elif not _rules.is_chef_eating() or _has_chef_left():
		var outcomes: Dictionary[int, StringName] = MatchOutcome.find_all(characters, _rules)
		print("[match] results: %s" % outcomes)
		_show_results()
		_tell_finished(outcomes)


## A match starts to load, with these players.
func prepare(cast: Dictionary[int, StringName], find_name: Callable) -> void:
	finish()
	characters = cast.duplicate()
	names.clear()
	for player_id: int in characters:
		names[player_id] = find_name.call(player_id)


## Everybody has loaded: from now on it can end. `rules` is null in the clients.
func begin(rules: CaptureRules) -> void:
	_rules = rules
	set_physics_process(multiplayer.is_server() and rules != null)


func finish() -> void:
	_rules = null
	_is_over = false
	set_physics_process(false)


## Only the host, with the results on the screen.
func return_to_lobby() -> void:
	if not _is_over:
		return
	finish()
	var players: PackedInt32Array = get_players.call()
	for player_id: int in players:
		notify_returned.rpc_id(player_id)


@rpc("authority", "call_local", "reliable")
func notify_match_finished(player_ids: PackedInt32Array, outcomes: Array[StringName]) -> void:
	var is_known: Callable = func(outcome: StringName) -> bool: return outcome in MatchOutcome.ALL
	if player_ids.size() != outcomes.size() or not outcomes.all(is_known):
		print("[match] ignored the results: they are not valid")
		return
	var found: Dictionary[int, StringName] = {}
	for index: int in player_ids.size():
		found[player_ids[index]] = outcomes[index]
	EventBus.match_finished.emit(found)


## It ends without winners.
@rpc("authority", "call_local", "reliable")
func notify_match_aborted(reason: StringName) -> void:
	if reason != CHEF_LEFT:
		print("[match] ignored the interruption: its reason is not valid")
		return
	EventBus.match_aborted.emit(reason)


@rpc("authority", "call_local", "reliable")
func notify_returned() -> void:
	returned.emit()


## The matches to test the network do not have one.
func _has_chef_left() -> bool:
	var players: PackedInt32Array = get_players.call()
	for player_id: int in characters:
		if characters[player_id] == GameConfig.CHEF:
			return not players.has(player_id)
	return false


func _show_results() -> void:
	_is_over = true
	_remaining = results_duration


func _tell_finished(outcomes: Dictionary[int, StringName]) -> void:
	var players: PackedInt32Array = get_players.call()
	for player_id: int in players:
		notify_match_finished.rpc_id(
			player_id, PackedInt32Array(outcomes.keys()), outcomes.values()
		)


func _tell_aborted(reason: StringName) -> void:
	var players: PackedInt32Array = get_players.call()
	for player_id: int in players:
		notify_match_aborted.rpc_id(player_id, reason)
