class_name LookMoves
extends RefCounted
## Which animation the others see of a player (GDD §10.2), from what its machine already shows of
## it. Nothing of this travels: it is only for the eyes.

const IDLE: StringName = &"idle"
const WALK: StringName = &"walk"
const SPRINT: StringName = &"sprint"
const CROUCH: StringName = &"crouch"
const CROUCH_WALK: StringName = &"crouch_walk"
const JUMP: StringName = &"jump"
const FALL: StringName = &"fall"
const LAND: StringName = &"land"
const USE: StringName = &"use"
const GRABBED: StringName = &"grabbed"
const CARRIED: StringName = &"carried"
const MARINATE: StringName = &"marinate"
const RESCUED: StringName = &"rescued"
const PLANT: StringName = &"plant"
const ROLL: StringName = &"roll"
const LOOK_FAR: StringName = &"look_far"
const DASH: StringName = &"dash"
## Only of the chef.
const GRAB: StringName = &"grab"
const MISS: StringName = &"miss"
const CARRY: StringName = &"carry"
const CARRY_WALK: StringName = &"carry_walk"
const PLACE: StringName = &"place"
const SMELL: StringName = &"smell"
## The ones that give a step with each foot.
const STEPS: Array[StringName] = [WALK, SPRINT, CROUCH_WALK, CARRY_WALK]
## What it does when it gets bored of standing there.
const REACTIONS: Array[StringName] = [&"bored", &"dance"]
## They go on while it walks or is carried. The others end as soon as it does something else.
const UNSTOPPABLE: Array[StringName] = [GRABBED, RESCUED, PLANT, GRAB, MISS]

## Metres per second. Slower than this, it stands.
const SLOWEST: float = 0.3
## Metres per second. Going up slower than this, it already falls.
const SLOWEST_RISE: float = 0.5
## Seconds in the air for the landing to be noticed: a step of the stairs is not a jump.
const SHORTEST_FLIGHT: float = 0.2
## Seconds of the landing, as long as its animation.
const LANDING: float = 0.27
## Seconds standing until it gets bored.
const PATIENCE: float = 10.0

## What is going on, as the match says, or empty: it uses something, it is carried…
var deed: StringName = &""
var is_crouched: bool = false
var is_rolling: bool = false
var is_airborne: bool = false
## It has somebody in its arms, and it does not let go: neither crouched nor in the air.
var is_loaded: bool = false
## The one to play, and how fast.
var animation: StringName = IDLE
var rate: float = 1.0

var _data: CharacterData
var _once: StringName = &""
var _once_left: float = 0.0
var _flight: float = 0.0
var _waiting: float = 0.0


func _init(data: CharacterData) -> void:
	_data = data


## Something that is done once, for those seconds.
func do_once(what: StringName, seconds: float) -> void:
	_once = what
	_once_left = seconds


## What nobody could see is not left for later.
func forget_once() -> void:
	_once = &""


## `speed` is along the floor and `rise`, upwards, in metres per second.
func advance(delta: float, speed: float, rise: float) -> void:
	_follow_flight(delta)
	_follow_once(delta, speed)
	rate = 1.0
	animation = _choose(speed, rise)
	_waiting = _waiting + delta if animation == IDLE else 0.0


## For a model that has not the one that was chosen: the chef has nothing for jumping or landing.
func choose_plain(speed: float) -> void:
	rate = 1.0
	animation = _choose_on_foot(speed)


## It is time for a reaction. Who asks says how long it lasts, with `do_once`.
func is_bored() -> bool:
	return _waiting >= PATIENCE


func _choose(speed: float, rise: float) -> StringName:
	if is_rolling:
		return ROLL
	if not _once.is_empty():
		return _once
	if not deed.is_empty():
		return deed
	if is_airborne and not is_loaded:
		return JUMP if rise > SLOWEST_RISE else FALL
	return _choose_on_foot(speed)


func _choose_on_foot(speed: float) -> StringName:
	if speed > SLOWEST:
		return _choose_step(speed)
	if is_loaded:
		return CARRY
	return CROUCH if is_crouched else IDLE


## Shorter legs have to move faster for the same way.
func _choose_step(speed: float) -> StringName:
	var pace: float = speed / _data.model_scale
	if is_crouched and not is_loaded:
		rate = pace / _data.crouch_speed
		return CROUCH_WALK
	if _does_sprint() and speed > (_walk_speed() + _data.sprint_speed) * 0.5:
		rate = pace / _data.sprint_speed
		return SPRINT
	rate = pace / _walk_speed()
	return CARRY_WALK if is_loaded else WALK


func _does_sprint() -> bool:
	return _data.sprint_speed > 0.0


## The chef does not sprint, and its speed is not in its data (GDD §5.1).
func _walk_speed() -> float:
	return _data.walk_speed if _does_sprint() else GameConfig.balance.chef_speed_by_phase[0]


func _follow_flight(delta: float) -> void:
	if is_airborne and deed.is_empty():
		_flight += delta
		return
	if _flight > SHORTEST_FLIGHT and deed.is_empty() and _once.is_empty():
		do_once(LAND, LANDING)
	_flight = 0.0


func _follow_once(delta: float, speed: float) -> void:
	_once_left -= delta
	var is_busy: bool = speed > SLOWEST or is_airborne or is_crouched or not deed.is_empty()
	if _once_left <= 0.0 or is_rolling or (is_busy and not UNSTOPPABLE.has(_once)):
		_once = &""
