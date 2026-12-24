class_name CaptureRules
extends RefCounted
## Status of each ingredient of a match: who is free, captured or out of it (GDD §3.3 and §6).
## It does not know where anybody is: who calls checks the distances. Only the host has one.

## The chef has caught that ingredient. If it was its last capture, `eliminated` comes after.
signal grabbed(player_id: int, captures: int)
## An ingredient is out of the match. The rules are already up to date when it arrives.
signal eliminated(player_id: int, reason: StringName)

enum Status { FREE, CARRIED, MARINATING, ELIMINATED, ESCAPED, SURVIVED }

const CAPTURES: StringName = &"captures"
const MARINATED: StringName = &"marinated"
const NOBODY_FREE: StringName = &"nobody_free"
const DISCONNECTED: StringName = &"disconnected"

var _marinate_duration: float
## Captures that eliminate each ingredient.
var _limits: Dictionary[int, int]
var _statuses: Dictionary[int, Status] = {}
var _captures: Dictionary[int, int] = {}
## Why each of the eliminated ones is out.
var _reasons: Dictionary[int, StringName] = {}
## Seconds left of who is marinating.
var _remaining: Dictionary[int, float] = {}


func _init(marinate_duration: float, limits: Dictionary[int, int]) -> void:
	_marinate_duration = marinate_duration
	_limits = limits.duplicate()
	for player_id: int in _limits:
		_statuses[player_id] = Status.FREE
		_captures[player_id] = 0


## The chef catches a free ingredient. False if it cannot: it carries only one.
func grab(player_id: int) -> bool:
	if not is_free(player_id) or carried() != 0:
		return false
	_captures[player_id] += 1
	_statuses[player_id] = Status.CARRIED
	grabbed.emit(player_id, _captures[player_id])
	var finished: Array[int] = []
	if _captures[player_id] >= _limits[player_id]:
		finished.append(player_id)
	_eliminate(finished, CAPTURES)
	return true


## The chef leaves the one that it carries in its post. False if it carries nobody.
func place() -> bool:
	var player_id: int = carried()
	if player_id == 0:
		return false
	_statuses[player_id] = Status.MARINATING
	_remaining[player_id] = _marinate_duration
	return true


## False if nobody has to be rescued there, or the rescuer is not a free ingredient.
func rescue(player_id: int, rescuer_id: int) -> bool:
	if status_of(player_id) != Status.MARINATING or not is_free(rescuer_id):
		return false
	_statuses[player_id] = Status.FREE
	_remaining.erase(player_id)
	return true


## False if that player is not a free ingredient.
func escape(player_id: int) -> bool:
	if not is_free(player_id):
		return false
	_statuses[player_id] = Status.ESCAPED
	_eliminate([], NOBODY_FREE)
	return true


## The last one in play has held out until the end. False if it is not a free ingredient.
func survive(player_id: int) -> bool:
	if not is_free(player_id):
		return false
	_statuses[player_id] = Status.SURVIVED
	return true


## An ingredient has left the session. Who had already escaped keeps its victory.
func forget(player_id: int) -> void:
	if is_in_play(player_id):
		_eliminate([player_id], DISCONNECTED)


## Lets the time of the marinating ones pass.
func advance(delta: float) -> void:
	var finished: Array[int] = []
	for player_id: int in _remaining:
		_remaining[player_id] -= delta
		if _remaining[player_id] <= 0.0:
			finished.append(player_id)
	_eliminate(finished, MARINATED)


## Who is not an ingredient of this match counts as eliminated: it can do nothing.
func status_of(player_id: int) -> Status:
	return _statuses.get(player_id, Status.ELIMINATED)


func captures_of(player_id: int) -> int:
	return _captures.get(player_id, 0)


## Why it was eliminated. Who left before the rules existed counts as disconnected.
func reason_of(player_id: int) -> StringName:
	return _reasons.get(player_id, DISCONNECTED)


## Seconds until it is eliminated. 0 if it is not marinating.
func remaining_of(player_id: int) -> float:
	return _remaining.get(player_id, 0.0)


## Who the chef is carrying, or 0.
func carried() -> int:
	var found: Array[int] = _players_in([Status.CARRIED])
	return 0 if found.is_empty() else found[0]


func is_free(player_id: int) -> bool:
	return status_of(player_id) == Status.FREE


func free_players() -> Array[int]:
	return _players_in([Status.FREE])


## It has not escaped, survived or been eliminated. The captured ones count.
func is_in_play(player_id: int) -> bool:
	return status_of(player_id) not in [Status.ELIMINATED, Status.ESCAPED, Status.SURVIVED]


func is_anybody_in_play() -> bool:
	return _statuses.keys().any(is_in_play)


## It has eliminated somebody, and everybody who did not escape.
func chef_wins() -> bool:
	return (
		not is_anybody_in_play()
		and not _players_in([Status.ELIMINATED]).is_empty()
		and _players_in([Status.SURVIVED]).is_empty()
	)


## Also the captured ones if nobody is free: nobody could rescue them (B3-D24).
func _eliminate(player_ids: Array[int], reason: StringName) -> void:
	var reasons: Dictionary[int, StringName] = {}
	for player_id: int in player_ids:
		reasons[player_id] = reason
		_leave_match(player_id)
	if _players_in([Status.FREE]).is_empty():
		for player_id: int in _players_in([Status.CARRIED, Status.MARINATING]):
			reasons[player_id] = NOBODY_FREE
			_leave_match(player_id)
	_reasons.merge(reasons)
	for player_id: int in reasons:
		eliminated.emit(player_id, reasons[player_id])


func _leave_match(player_id: int) -> void:
	_statuses[player_id] = Status.ELIMINATED
	_remaining.erase(player_id)


func _players_in(statuses: Array[Status]) -> Array[int]:
	return _statuses.keys().filter(func(id: int) -> bool: return _statuses[id] in statuses)
