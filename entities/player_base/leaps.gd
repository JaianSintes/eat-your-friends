class_name Leaps
extends Node3D
## The jumps and the landings of an ingredient, in every machine: each one finds them in how that
## body moves, as with the Footsteps. The chef does not jump, and goes up the steps on its own.

const SOUNDS: SoundLibrary = preload(SoundLibrary.PATH)
## Metres per second, up or down. Slower than this, it goes on standing.
const SLOWEST_RISE: float = 1.0
## Metres in one step. More than this is not to jump: it has been put in another place.
const LONGEST: float = 1.5
## Seconds in the air for the landing to be heard: a step of the stairs is not a jump.
const SHORTEST_FLIGHT: float = 0.2
## Metres over the last floor for it to be a jump, and not an edge or the end of a ramp.
const LOWEST_JUMP: float = 0.25

var _body: PlayerBase
var _last_height: float = 0.0
var _is_airborne: bool = false
var _flight: float = 0.0
var _is_falling: bool = false
## Height of the floor that it has left.
var _floor: float = 0.0
var _has_jumped: bool = false
## How it left the floor, and whether it has been like that until now.
var _left_crouched: bool = false
var _is_quiet: bool = false


func _ready() -> void:
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	var rise: float = global_position.y - _last_height
	_last_height = global_position.y
	if absf(rise) > LONGEST or _body.captivity.is_active() or _body.visual.is_lying():
		start_again()
		return
	if _is_airborne and _has_bounced(rise / delta):
		_land()
		_leave_floor(global_position.y - rise)
	if _is_airborne:
		_flight += delta
		_is_quiet = _is_quiet and _body.is_crouched
	elif absf(rise) / delta < SLOWEST_RISE:
		# It asks the level, so it is not looked at in every frame.
		return
	var was_airborne: bool = _is_airborne
	_is_airborne = not _body.probe.is_held_at(_body.global_position)
	if _is_airborne and not was_airborne:
		_leave_floor(global_position.y - rise)
	if _is_airborne and not _has_jumped and global_position.y - _floor >= LOWEST_JUMP:
		_has_jumped = true
		_play(SoundLibrary.JUMP, _left_crouched)
	if was_airborne and not _is_airborne:
		_land()


func start(body: PlayerBase) -> void:
	_body = body
	start_again()
	set_physics_process(body.data.can_jump)


## It has been put in another place: it has neither jumped nor fallen there.
func start_again() -> void:
	_last_height = global_position.y
	_is_airborne = false
	_is_falling = false
	_flight = 0.0


## The instant when it touches the floor is not always seen, as with the Footsteps: who goes up
## after falling has landed and jumped again.
func _has_bounced(speed: float) -> bool:
	if absf(speed) < SLOWEST_RISE:
		return false
	var was_falling: bool = _is_falling
	_is_falling = speed < 0.0
	return was_falling and not _is_falling


func _leave_floor(height: float) -> void:
	_floor = height
	_has_jumped = false
	_left_crouched = _body.is_crouched
	_is_quiet = _left_crouched


## To crouch in the air does not make it quiet, as in the middle of a step.
func _land() -> void:
	if _flight > SHORTEST_FLIGHT:
		_play(SoundLibrary.LAND, _is_quiet)
	_flight = 0.0
	_is_falling = false


## As far as its steps.
func _play(id: StringName, is_quiet: bool) -> void:
	var metres: float = Footsteps.reach(false, is_quiet, false)
	var gain: float = Footsteps.own_gain(_body)
	PlacedSound.play_at(self, global_position, SOUNDS.find(id), metres, gain)
