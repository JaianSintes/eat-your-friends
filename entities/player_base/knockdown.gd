class_name Knockdown
extends Node
## A Dash has knocked this ingredient down (GDD §4.3): it flies, falls and rolls on, slower and
## slower, and until it gets up it can do nothing. The chef can grab it.
##
## Every machine counts its own time, from the message of the host. Only the one of its player
## moves the body, in the state Pushed.

var _body: PlayerBase
## Seconds until it gets up.
var _left: float = 0.0
## Null when it does not move any more.
var _fall: FallRules
var _direction: Vector3 = Vector3.ZERO
## Seconds since the push, only where it moves the body.
var _elapsed: float = 0.0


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


## `way` are the metres of the push, and `speed` the one that it starts with.
func fall(way: Vector3, speed: float) -> void:
	var dash: AbilityData = GameConfig.abilities[&"dash"]
	_left = dash.knockdown_duration
	_fall = FallRules.new(way.length(), dash.tumble_distance, speed, _left)
	_direction = way.normalized()
	_elapsed = 0.0
	_body.set_lit(false)
	_body.visual.set_lying(true)
	_body.visual.set_limp(true)
	set_physics_process(true)


## It gets up, or the chef has it.
func stop() -> void:
	if not is_active() and not is_physics_processing():
		return
	_left = 0.0
	_fall = null
	_body.visual.set_lying(false)
	_body.visual.set_limp(false)
	set_physics_process(false)


## The part of the way of one step.
func advance(delta: float) -> Vector3:
	if _fall == null:
		return Vector3.ZERO
	var before: float = _fall.metres_at(_elapsed)
	_elapsed += delta
	return _direction * (_fall.metres_at(_elapsed) - before)


## Something solid is in its way.
func crash() -> void:
	_fall = null
