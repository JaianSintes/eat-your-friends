class_name Knockdown
extends Node
## A Dash has knocked this ingredient down (GDD §4.3): it flies, slides over the floor and lies
## there, and until it gets up it can do nothing. The chef can grab it.
##
## Every machine counts its own time, from the message of the host. Only the one of its player
## moves the body, in the state Pushed.

var _body: PlayerBase
## Seconds until it gets up.
var _left: float = 0.0
## Metres that it still has to go, and all of them.
var _way: Vector3 = Vector3.ZERO
var _length: float = 0.0
## Metres per second at the start.
var _speed: float = 0.0


func _ready() -> void:
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		stop()


func start(body: PlayerBase) -> void:
	_body = body


func is_active() -> bool:
	return _left > 0.0


func fall(way: Vector3, speed: float, seconds: float) -> void:
	_way = way
	_length = way.length()
	_speed = speed
	_left = seconds
	_body.set_lit(false)
	_body.visual.set_lying(true)
	set_physics_process(true)


## It gets up, or the chef has it.
func stop() -> void:
	if not is_active() and not is_physics_processing():
		return
	_left = 0.0
	_way = Vector3.ZERO
	_body.visual.set_lying(false)
	set_physics_process(false)


## The part of the way of one step. It brakes evenly, so it ends exactly there.
func advance(delta: float) -> Vector3:
	if _way.is_zero_approx():
		return Vector3.ZERO
	var speed: float = _speed * sqrt(_way.length() / _length)
	var step: Vector3 = _way.limit_length(speed * delta)
	_way -= step
	return step


## Something solid is in its way.
func crash() -> void:
	_way = Vector3.ZERO
