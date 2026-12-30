class_name CaptureRules
extends RefCounted
## Status of each ingredient of a match: who is free, captured or out of it (GDD §3.3 and §6).
## It does not know where anybody is: who calls checks the distances. Only the host has one.

## The chef has caught that ingredient. If it was its last capture, `eliminated` comes after.
signal grabbed(player_id: int, captures: int)
## An ingredient is out of the match. The rules are already up to date when it arrives.
signal eliminated(player_id: int, reason: StringName)
## Its time to marinate has ended. It can still be rescued.
signal dish_ready(player_id: int)
## The chef eats it: one for each time that somebody is eliminated, whoever else is out then too.
## `eliminated` comes after.
signal eaten(player_id: int)

enum Status { FREE, CARRIED, PLACED, MARINATING, READY, ELIMINATED, ESCAPED, SURVIVED }

## Where the others can rescue it: before its dressing is complete, while it marinates, or ready.
const IN_POST: Array[Status] = [Status.PLACED, Status.MARINATING, Status.READY]

const CAPTURES: StringName = &"captures"
const MARINATED: StringName = &"marinated"
const NOBODY_FREE: StringName = &"nobody_free"
const DISCONNECTED: StringName = &"disconnected"

## What has to be done to who is placed before its time begins.
var dressings: Dressings = Dressings.new()
## Who slips out of the hands of the chef.
var butter: Butter
## Captures that eliminate each ingredient. A preservative gives one more.
var limits: Dictionary[int, int]
## Without light, no dish goes on marinating.
var is_frozen: bool = false

var _marinate_duration: float
var _eat_duration: float
## Seconds left of the meal of the chef, and of being stunned.
var _eating: float = 0.0
var _stunned: float = 0.0
var _statuses: Dictionary[int, Status] = {}
var _captures: Dictionary[int, int] = {}
## Why each of the eliminated ones is out.
var _reasons: Dictionary[int, StringName] = {}
## Seconds left of who is marinating.
var _remaining: Dictionary[int, float] = {}


func _init(
	marinate_duration: float,
	first_limits: Dictionary[int, int],
	eat_duration: float = 0.0,
	butter_time: float = 0.0
) -> void:
	_marinate_duration = marinate_duration
	_eat_duration = eat_duration
	butter = Butter.new(butter_time)
	limits = first_limits.duplicate()
	for player_id: int in limits:
		_statuses[player_id] = Status.FREE
		_captures[player_id] = 0


## The chef catches a free ingredient. False if it cannot: it carries only one, and none while it
## eats or is stunned. Nor somebody with butter.
func grab(player_id: int) -> bool:
	if not is_free(player_id) or carried() != 0 or _is_chef_busy():
		return false
	if butter.stops_grab(player_id):
		return false
	_captures[player_id] += 1
	_statuses[player_id] = Status.CARRIED
	grabbed.emit(player_id, _captures[player_id])
	var finished: Array[int] = []
	if _captures[player_id] >= limits[player_id]:
		finished.append(player_id)
	_eliminate(finished, CAPTURES)
	return true


## The chef leaves the one that it carries in its post. False if it carries nobody.
func place() -> bool:
	var player_id: int = carried()
	if player_id == 0:
		return false
	_statuses[player_id] = Status.PLACED
	_marinate_if_dressed(player_id)
	return true


## The chef uses a condiment on who is in a post. False if that one does not need it.
func dress(player_id: int, condiment: StringName) -> bool:
	if status_of(player_id) != Status.PLACED or not dressings.apply(player_id, condiment):
		return false
	_marinate_if_dressed(player_id)
	return true


## The chef eats a dish that is ready: it is out from the first bite. False if it cannot.
func eat(player_id: int) -> bool:
	if status_of(player_id) != Status.READY or carried() != 0 or _is_chef_busy():
		return false
	_eliminate([player_id], MARINATED)
	return true


## Somebody attacks the chef: it leaves its meal and lets go who it carries. Returns who, or 0.
## That capture counts.
func stun_chef(duration: float) -> int:
	var freed: int = carried()
	if freed != 0:
		_statuses[freed] = Status.FREE
	_eating = 0.0
	_stunned = maxf(_stunned, duration)
	return freed


## False if nobody has to be rescued there, or the rescuer is not a free ingredient.
func rescue(player_id: int, rescuer_id: int) -> bool:
	if not status_of(player_id) in IN_POST or not is_free(rescuer_id):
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


## Lets the time of the marinating ones pass, and the one of what holds the chef.
func advance(delta: float) -> void:
	_eating = maxf(_eating - delta, 0.0)
	_stunned = maxf(_stunned - delta, 0.0)
	butter.advance(delta)
	var cooked: float = 0.0 if is_frozen else delta
	var finished: Array[int] = []
	for player_id: int in _remaining:
		_remaining[player_id] -= cooked
		if _remaining[player_id] <= 0.0:
			finished.append(player_id)
	for player_id: int in finished:
		_statuses[player_id] = Status.READY
		_remaining.erase(player_id)
		dish_ready.emit(player_id)


## Who is not an ingredient of this match counts as eliminated: it can do nothing.
func status_of(player_id: int) -> Status:
	return _statuses.get(player_id, Status.ELIMINATED)


## Why it was eliminated. Who left before the rules existed counts as disconnected.
func reason_of(player_id: int) -> StringName:
	return _reasons.get(player_id, DISCONNECTED)


## Seconds until its dish is ready. 0 if it is not marinating.
func remaining_of(player_id: int) -> float:
	return _remaining.get(player_id, 0.0)


## Who the chef is carrying, or 0.
func carried() -> int:
	var found: Array[int] = _players_in([Status.CARRIED])
	return 0 if found.is_empty() else found[0]


## It stands still, and catches nobody.
func is_chef_eating() -> bool:
	return _eating > 0.0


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


func _is_chef_busy() -> bool:
	return is_chef_eating() or _stunned > 0.0


## Also the captured ones if nobody is free: nobody could rescue them (B3-D24).
func _eliminate(player_ids: Array[int], reason: StringName) -> void:
	var reasons: Dictionary[int, StringName] = {}
	var in_arms: int = carried()
	for player_id: int in player_ids:
		reasons[player_id] = reason
		_leave_match(player_id)
	if _players_in([Status.FREE]).is_empty():
		for player_id: int in _statuses.keys().filter(is_in_play):
			reasons[player_id] = NOBODY_FREE
			_leave_match(player_id)
	_reasons.merge(reasons)
	_start_meal(reasons, in_arms)
	for player_id: int in reasons:
		eliminated.emit(player_id, reasons[player_id])


## The one in its arms, or else the first one. Nobody eats who has left the session.
func _start_meal(reasons: Dictionary[int, StringName], in_arms: int) -> void:
	var dishes: Array[int] = reasons.keys().filter(
		func(id: int) -> bool: return reasons[id] != DISCONNECTED
	)
	if not dishes.is_empty():
		_eating = _eat_duration
		eaten.emit(in_arms if in_arms in dishes else dishes[0])


func _marinate_if_dressed(player_id: int) -> void:
	if dressings.missing_of(player_id).is_empty():
		_statuses[player_id] = Status.MARINATING
		_remaining[player_id] = _marinate_duration


func _leave_match(player_id: int) -> void:
	_statuses[player_id] = Status.ELIMINATED
	_remaining.erase(player_id)


func _players_in(statuses: Array[Status]) -> Array[int]:
	return _statuses.keys().filter(func(id: int) -> bool: return _statuses[id] in statuses)
