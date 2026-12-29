class_name Roll
extends Ability
## Roll of the potato (GDD §4.3): it throws itself on its side and rolls, slowly on the flat and
## faster and faster down a slope, until its time passes or it crashes.
##
## Who rolls moves its own body, and says when it ends. The others see it with its movement.

## Part of its speed that it has to keep. With less, it has crashed.
const LEAST_ADVANCE: float = 0.5
## Metres per second. On a slope it can stop for a moment, before going down.
const SLOWEST: float = 1.0

var _velocity: Vector3 = Vector3.ZERO
var _left: float = 0.0


func _ready() -> void:
	set_physics_process(false)


func start(_choice: int) -> bool:
	_left = data.max_duration
	if body.is_local:
		var keys: Vector2 = body.intent.direction
		var way: Vector3 = Vector3(keys.x, 0.0, -keys.y).normalized()
		if way.is_zero_approx():
			way = Vector3.FORWARD
		_velocity = way.rotated(Vector3.UP, body.input.yaw) * data.flat_speed
		body.enter_state(&"UsingAbility")
	if link.multiplayer.is_server():
		body.sync.grant_speed(data.max_speed, data.max_duration)
	body.visual.set_lying(true)
	set_physics_process(true)
	return true


func finish() -> void:
	set_physics_process(false)
	# A Dash can be what ends it.
	body.visual.set_lying(body.knockdown.is_active())
	if is_active and link.multiplayer.is_server():
		body.sync.end_speed()
	super()


## Its own body gets up at once, without waiting for the host to say that it is over.
func leave() -> void:
	if is_active:
		body.visual.set_lying(body.knockdown.is_active())
		link.stop()


func move(delta: float) -> bool:
	if _left <= 0.0:
		return false
	if body.is_on_floor():
		_velocity = RollRules.advance(_velocity, body.get_floor_normal(), data, delta)
	var keys: Vector3 = Vector3(body.intent.direction.x, 0.0, -body.intent.direction.y)
	var way: Vector3 = RollRules.steer(_velocity, keys.rotated(Vector3.UP, body.input.yaw), data)
	if body.probe.is_somebody_ahead(way * delta):
		return false
	body.glide(way, delta)
	return way.length() < SLOWEST or not _has_crashed(way)


## In every machine: whoever does not hear that it has ended sees it end here.
func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		finish()


func _has_crashed(way: Vector3) -> bool:
	return body.get_real_velocity().dot(way.normalized()) < way.length() * LEAST_ADVANCE
