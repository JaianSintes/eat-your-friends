class_name HeightValidator
extends RefCounted
## The host checks that a client does not fly (TECH_SPEC §7.4). From the last place where the
## player had something under its feet, it can go up one jump, and then it has to fall.
##
## What there is under its feet is decided by the host with its own level.

## Seconds that a message can be late without a correction. After a longer silence, the player
## could have landed and jumped again: it is believed once, until it is seen on the floor.
const DELAY: float = 0.25
## Who jumps on landing touches the floor between two messages, or in one that is lost: then
## it goes up again close to something that can hold it. This is how many seconds of the
## fastest climb count as close.
const UNSEEN: float = 0.1
## Less than this is not going up: it is the error of the numbers.
const RISE: float = 0.01

## Gives the distance from a place to what would hold the player there: 0 if it is standing on
## it, or infinite if there is nothing up to the distance of the second argument.
var _find_support: Callable
var _highest_jump: float
var _gravity: float
var _time_up: float
## Seconds after leaving the floor when the fall has begun for sure.
var _falls_after: float
var _reach: float
var _support: Vector3
## Height from which the jump is counted.
var _base: float
## Last moment when it could be on the floor.
var _left_at: float
var _heard_at: float
var _is_believed: bool = true
## After a correction, until the player is seen standing.
var _has_to_stand: bool = false
var _last_height: float
## Height of what was below in the last message.
var _last_floor: float


func _init(
	data: CharacterData, tolerance: float, start: Vector3, now: float, find_support: Callable
) -> void:
	_find_support = find_support
	var speed: float = Motion.jump_speed(data.jump_height, data.gravity)
	_highest_jump = data.jump_height * tolerance
	_gravity = data.gravity
	_time_up = speed / data.gravity
	_falls_after = _time_up + data.coyote_time + DELAY
	_reach = speed * UNSEEN
	_support = start
	_start_from_support(now)


## Returns false, without changes, if the player could not be there.
func accept(place: Vector3, now: float) -> bool:
	var distance: float = _find_support.call(place, _reach)
	if place.distance_to(_support) < RISE:
		# The host itself sent the player there.
		distance = 0.0
	var is_supported: bool = distance == 0.0
	if _has_to_stand and not is_supported:
		return false
	var floor_below: float = place.y - distance
	var base: float = _base
	var left_at: float = _left_at
	var silence: float = now - _heard_at
	var is_excused: bool = silence > DELAY and _is_believed
	if is_excused:
		# In that time it could climb as many times as jumps fit in it.
		base += _highest_jump * floorf(silence / _time_up)
		left_at = now
	elif place.y > _last_height + RISE:
		var bounced_on: float = maxf(floor_below, _last_floor)
		if bounced_on > -INF and bounced_on <= base + _highest_jump:
			base = bounced_on
			left_at = now
	var highest: float = base + _highest_jump
	if not is_supported:
		var falling: float = maxf(now - left_at - _falls_after, 0.0)
		highest -= _gravity * falling * falling * 0.5
	if place.y > highest:
		return false
	_heard_at = now
	_last_height = place.y
	_last_floor = floor_below
	_base = place.y if is_supported else base
	_left_at = now if is_supported else left_at
	if is_supported:
		_support = place
		_is_believed = true
		_has_to_stand = false
	elif is_excused:
		_is_believed = false
	return true


## A correction: the player starts again from the last place where it was standing. It has to be
## seen there first. If not, who ignores the corrections would win a new jump with each one.
func go_back(now: float) -> Vector3:
	_start_from_support(now)
	_has_to_stand = true
	return _support


func _start_from_support(now: float) -> void:
	_base = _support.y
	_last_height = _support.y
	_last_floor = _support.y
	_left_at = now
	_heard_at = now
	_is_believed = true
