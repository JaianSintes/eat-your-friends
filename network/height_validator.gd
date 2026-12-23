class_name HeightValidator
extends RefCounted
## The host checks that a client does not fly (TECH_SPEC §7.4). From the last place where the
## player was standing, it can go up one jump, or one step if it is the chef, and then it has to
## fall. Only being seen standing
## again gives it another jump: each message carries the last place where it stood, so that a
## landing is known even if it was between two messages or its message was lost.
##
## What holds the player is decided by the host with its own level.

## Seconds that a message can be late without a correction. After a longer silence, the player
## could have just left the floor: it is believed once, until it is seen standing.
const DELAY: float = 0.25
## Metres. Closer than this it is the same place.
const SAME_PLACE: float = 0.01

## Whether a player would be standing in that place.
var _is_held_at: Callable
## Nobody can stand higher: the chef could not grab it there (GDD §8.1).
var _highest_support: float
var _highest_jump: float
var _gravity: float
var _time_up: float
## Seconds after leaving the floor when the fall has begun for sure.
var _falls_after: float
var _support: Vector3
## Last moment when it could be on the floor.
var _left_at: float
var _heard_at: float
var _is_believed: bool = true
## After a correction, until the player is seen standing.
var _has_to_stand: bool = false


func _init(
	data: CharacterData,
	tolerance: float,
	start: Vector3,
	now: float,
	is_held_at: Callable,
	highest_support: float
) -> void:
	_is_held_at = is_held_at
	_highest_support = highest_support
	_highest_jump = data.highest_rise() * tolerance
	_gravity = data.gravity
	_time_up = Motion.jump_speed(data.highest_rise(), data.gravity) / data.gravity
	_falls_after = _time_up + data.coyote_time + DELAY
	_support = start
	_start_from_support(now)


## Returns false, without changes, if the player could not be there.
func accept(place: Vector3, now: float) -> bool:
	var is_supported: bool = _is_held_at.call(place)
	if place.y > _highest_support + SAME_PLACE:
		# On a roof or a wall. After a silence, there would be time to climb there.
		is_supported = false
	if place.distance_to(_support) < SAME_PLACE:
		# The host itself sends the player there.
		is_supported = true
	if _has_to_stand and not is_supported:
		return false
	var silence: float = now - _heard_at
	var is_excused: bool = silence > DELAY and _is_believed
	var highest: float = _support.y + _highest_jump
	if is_supported:
		# In that time it could climb as many times as jumps fit in it.
		highest += _highest_jump * floorf(silence / _time_up)
	elif not is_excused:
		var falling: float = maxf(now - _left_at - _falls_after, 0.0)
		highest -= _gravity * falling * falling * 0.5
	if place.y > highest:
		return false
	_heard_at = now
	if is_supported:
		_support = place
		_left_at = now
		_is_believed = true
		_has_to_stand = false
	elif is_excused:
		_left_at = now
		_is_believed = false
	return true


## A correction: the player starts again from the last place where it was standing. It has to be
## seen there first. If not, who ignores the corrections would win a new jump with each one.
func go_back(now: float) -> Vector3:
	_start_from_support(now)
	_has_to_stand = true
	return _support


func _start_from_support(now: float) -> void:
	_left_at = now
	_heard_at = now
	_is_believed = true
