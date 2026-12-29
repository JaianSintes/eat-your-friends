class_name Dash
extends Ability
## Dash of the steak (GDD §4.3): some metres forward in an instant. The host pushes the
## ingredients that it goes through, and the chef stops it.
##
## Who dashes moves its own body, like always, and the others see it with its movement.

## Metres that do not matter.
const NEARLY: float = 0.001
## Seconds. The times of two messages can be nearer than the steps between them, and then who runs
## would look like who dashes: it is better to wait for the next one.
const SHORTEST_LOOK: float = 0.03

var _direction: Vector3 = Vector3.FORWARD
## Metres left, only for who dashes.
var _ahead: float = 0.0
var _left: float = 0.0
## Only on the host: seconds in which the dash can still be seen here, the last place where it
## was seen and when, and who has been pushed.
var _watch_left: float = 0.0
var _place: Vector3
var _time: float = 0.0
## Of the physics steps, for the body of the host.
var _steps: float = 0.0
## Metres of the dash that have been seen, and whether the last ones were as fast as it is.
var _seen: float = 0.0
var _was_fast: bool = false
var _pushed: Array[int] = []


func _ready() -> void:
	set_physics_process(false)


func start(_choice: int) -> bool:
	_left = data.duration
	if body.is_local:
		_direction = Vector3.FORWARD.rotated(Vector3.UP, body.input.yaw)
		_ahead = data.distance
		body.enter_state(&"UsingAbility")
	if link.multiplayer.is_server():
		body.sync.grant(data.distance, data.duration)
		_watch_left = data.duration + MovementSync.LONGEST_TRIP
		_place = body.sync.latest_place()
		_steps = 0.0
		_time = _latest_time()
		_seen = 0.0
		_was_fast = false
		_pushed.clear()
	set_physics_process(true)
	return true


func move(delta: float) -> bool:
	var step: float = minf(speed() * delta, _ahead)
	if body.probe.is_somebody_ahead(_direction * step):
		return false
	_ahead -= step
	body.glide(_direction * step / delta, delta)
	return _ahead > NEARLY


func speed() -> float:
	return data.distance / data.duration


func _physics_process(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			finish()
	_watch_left -= delta
	_steps += delta
	if _watch_left > 0.0:
		_look_for_pushes()
	elif _left <= 0.0:
		set_physics_process(false)


## Only on the host. The dash of a client arrives late, and nobody says when it starts: it is
## seen in its speed, which no legs reach.
func _look_for_pushes() -> void:
	# The match can be over, or the chef has it, or it hides in some furniture: the jump to its
	# new place is as fast as a dash.
	var is_free: bool = (
		link.capture.rules != null
		and link.capture.rules.is_free(body.player_id)
		and not body.captivity.is_active()
	)
	if not is_free:
		_watch_left = 0.0
		return
	var from: Vector3 = _place
	var elapsed: float = _latest_time() - _time
	if elapsed <= 0.0 or (elapsed < SHORTEST_LOOK and not body.is_local):
		return
	_place = body.sync.latest_place()
	_time += elapsed
	var way: Vector3 = _place - from
	way.y = 0.0
	var is_fast: bool = way.length() / elapsed >= lerpf(body.top_speed(), speed(), 0.5)
	# If it stops between two messages, the last metres look slower. After them, it only walks.
	var is_end: bool = _was_fast and not is_fast
	_was_fast = is_fast
	if way.length() < NEARLY or not is_fast and not is_end:
		return
	var left: float = maxf(data.distance - _seen, 0.0)
	var to: Vector3 = from.lerp(_place, minf(left / way.length(), 1.0)) if is_end else _place
	_seen += way.length()
	for player_id: int in link.capture.rules.free_players():
		var other: PlayerBase = link.find_player.call(player_id)
		if other == null or other == body or _pushed.has(player_id):
			continue
		if _goes_through(other, from, to):
			_pushed.append(player_id)
			link.push(player_id, way.normalized() * data.push_distance, speed())


## The one of the host moves in each step, and several steps can run at the same time.
func _latest_time() -> float:
	return _steps if body.is_local else body.sync.latest_time()


## Where this machine shows the other one, which is nearer to what who dashes has seen.
func _goes_through(other: PlayerBase, from: Vector3, to: Vector3) -> bool:
	var place: Vector3 = other.global_position
	var nearest: Vector3 = Geometry3D.get_closest_point_to_segment(place, from, to)
	var apart: Vector3 = place - nearest
	# One is not above the other: who is crouched passes under who stands on a table.
	var is_level: bool = -other.probe.height() < apart.y and apart.y < body.probe.height()
	apart.y = 0.0
	return is_level and apart.length() < body.data.body_radius + other.data.body_radius
