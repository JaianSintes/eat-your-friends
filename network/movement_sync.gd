class_name MovementSync
extends Node
## Component of a player: sends its movement if it is the local one, and shows it if not.
## On the host it also checks it. The RPCs are in MovementLink.

const SENDS_PER_SECOND: int = 30
## Seconds that the host waits to see what it has authorised: the message has to go, and the
## movement has to come back.
const LONGEST_TRIP: float = 1.0

## Movements that the host has not accepted.
var corrections: int = 0
## Seconds. The tests give their own, so that they do not wait.
var clock: Callable = func() -> float: return Time.get_ticks_usec() / 1_000_000.0
var buffer: SnapshotBuffer = SnapshotBuffer.new()

var _body: PlayerBase
var _link: MovementLink
## Only on the host, for the players of the others.
var _validator: MovementValidator
var _height: HeightValidator
var _steps: int = 0
## Only on the local player: the last state in which something held it.
var _standing: MovementState
## Where a correction has just put it. Until the host sees it there, it accepts nothing else.
var _returned_to: Vector3 = Vector3.INF
var _clock: StepClock = StepClock.new()
## Only on the host: how fast an ability takes it, and until when.
var _fast_speed: float = 0.0
var _fast_until: float = 0.0


func _ready() -> void:
	set_process(false)
	set_physics_process(false)


func start(body: PlayerBase, link: MovementLink) -> void:
	_body = body
	_link = link
	if body.is_local:
		link.corrected.connect(_obey)
		set_physics_process(true)
		return
	link.received.connect(_on_received)
	if multiplayer.is_server():
		start_checking(body.global_position)
	set_process(true)


## Only on the host. The player is standing there.
func start_checking(place: Vector3) -> void:
	var tolerance: float = GameConfig.balance.speed_tolerance
	_validator = MovementValidator.new(tolerance, place, _now())
	_height = HeightValidator.new(
		_body.data,
		tolerance,
		place,
		_now(),
		_body.probe.is_held_at,
		GameConfig.balance.max_standing_height
	)


## Whoever was captured moves on its own again, from there. What it did before does not count.
func restart(place: Vector3) -> void:
	buffer.clear()
	_standing = null
	_returned_to = Vector3.INF
	_fast_until = 0.0
	if _validator != null:
		start_checking(place)


## Where the player is, as far as this machine knows. What it shows of the others is older.
func latest_place() -> Vector3:
	var state: MovementState = buffer.newest()
	return _body.global_position if state == null else state.position


## When it was there, in the clock of who moves.
func latest_time() -> float:
	var state: MovementState = buffer.newest()
	return _now() if state == null else state.time


## Only on the host: an ability or a push takes it further than its legs. The metres have to be
## seen in those seconds, and what the messages take.
func grant(metres: float, seconds: float) -> void:
	if _validator != null:
		_validator.grant(metres, _now() + seconds + LONGEST_TRIP)


## The same, for an ability that lasts: nobody knows how many metres it will be.
func grant_speed(speed: float, seconds: float) -> void:
	_fast_speed = speed
	_fast_until = _now() + seconds + LONGEST_TRIP


## That ability has ended, maybe before its time: only what is on its way still counts.
func end_speed() -> void:
	_fast_until = minf(_fast_until, _now() + LONGEST_TRIP)


## Why the player cannot have moved there, or empty if it can.
func find_problem(state: MovementState) -> StringName:
	var place: Vector3 = state.position
	if not _body.probe.is_over_ground(place):
		return &"below the floor"
	if not _body.probe.fits_at(place):
		return &"inside something solid"
	var speed: float = _body.allowed_speed(state.is_crouched)
	if _body.probe.is_by_somebody(place):
		# They can push it.
		speed = GameConfig.fastest_speed()
	if _now() < _fast_until:
		speed = maxf(speed, _fast_speed)
	if not _validator.accept(place, speed, _now()):
		return &"too fast"
	if not _height.accept(place, _now()):
		return &"too high"
	return &""


## After the body: this node is its child.
func _physics_process(delta: float) -> void:
	_steps += 1
	var state: MovementState = _body.state_at(_clock.advance(delta, _now()))
	if _body.captivity.is_active():
		return
	if _returned_to.is_finite():
		# In this step it may have jumped already.
		state.position = _returned_to
		_returned_to = Vector3.INF
		_standing = state
	elif _body.is_on_floor():
		_standing = state
	if _steps * SENDS_PER_SECOND >= Engine.physics_ticks_per_second:
		_steps = 0
		_link.send(state, _standing)


func _process(_delta: float) -> void:
	if _body.captivity.is_active():
		return
	var state: MovementState = buffer.sample(_now())
	if state != null:
		_body.show_state(state)


func _obey(place: Vector3) -> void:
	# Sent before the host knew that it was captured, or that it had left the match.
	if _body.captivity.is_active() or not is_inside_tree():
		return
	_body.teleport(place)
	_returned_to = place


func _on_received(player_id: int, state: MovementState) -> void:
	# The link outlives the match: the messages of the last moments still arrive.
	if not is_inside_tree():
		return
	# The host places who is captured: what its client says does not count.
	if player_id != _body.player_id or _body.captivity.is_active():
		return
	if _validator != null:
		check(state)
		_link.relay(player_id, state)
	buffer.add(state, _now())


## Only on the host. Returns false, with the state corrected, if the player cannot be there.
##
## It goes back to where it was standing: from the air it would have to fall again, and that
## would look like flying. The others see it there too, whether it obeys or not.
func check(state: MovementState) -> bool:
	var problem: StringName = find_problem(state)
	if problem.is_empty():
		return true
	var place: Vector3 = _height.go_back(_now())
	_validator.go_back(place)
	state.position = place
	corrections += 1
	if OS.is_debug_build():
		print("[net] movement of %d corrected: %s" % [_body.player_id, problem])
	_link.correct(_body.player_id, place)
	return false


func _now() -> float:
	return clock.call()
