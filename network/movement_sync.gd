class_name MovementSync
extends Node
## Component of a player: sends its movement if it is the local one, and shows it if not.
## On the host it also checks it. The RPCs are in MovementLink.

const SENDS_PER_SECOND: int = 30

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
var _clock: StepClock = StepClock.new()


func _ready() -> void:
	set_process(false)
	set_physics_process(false)


func start(body: PlayerBase, link: MovementLink) -> void:
	_body = body
	_link = link
	if body.is_local:
		link.corrected.connect(body.teleport)
		set_physics_process(true)
		return
	link.received.connect(_on_received)
	if multiplayer.is_server():
		var tolerance: float = GameConfig.balance.speed_tolerance
		_validator = MovementValidator.new(tolerance, body.global_position, _now())
		_height = HeightValidator.new(
			body.data, tolerance, body.global_position, _now(), body.distance_to_support
		)
	set_process(true)


## After the body: this node is its child.
func _physics_process(delta: float) -> void:
	_steps += 1
	var time: float = _clock.advance(delta, _now())
	if _steps * SENDS_PER_SECOND >= Engine.physics_ticks_per_second:
		_steps = 0
		_link.send(_body.state_at(time))


func _process(_delta: float) -> void:
	var state: MovementState = buffer.sample(_now())
	if state != null:
		_body.show_state(state)


func _on_received(player_id: int, state: MovementState) -> void:
	if player_id != _body.player_id:
		return
	if _validator != null:
		if not _is_possible(state):
			_reject()
			return
		_link.relay(player_id, state)
	buffer.add(state, _now())


func _is_possible(state: MovementState) -> bool:
	var place: Vector3 = state.position
	return (
		_body.is_over_ground(place)
		and _validator.accept(place, _body.allowed_speed(state.is_crouched), _now())
		and _height.accept(place, _now())
	)


## It goes back to where it was standing: from the air it would have to fall again, and that
## would look like flying.
func _reject() -> void:
	var place: Vector3 = _height.go_back(_now())
	_validator.go_back(place)
	corrections += 1
	if OS.is_debug_build():
		print("[net] movement of %d corrected" % _body.player_id)
	_link.correct(_body.player_id, place)


func _now() -> float:
	return clock.call()
