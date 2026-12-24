class_name KitchenTestSuite
extends GdUnitTestSuite
## A real body in the real level, and what the host says about its movement.

const KITCHEN: PackedScene = preload("res://levels/kitchen/kitchen.tscn")
const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")
const STEPS_PER_MESSAGE: int = 2
## The steps are the same as in the game, but more of them fit in a second.
const HURRY: int = 32

var _level: Node3D
var _player: PlayerBase
var _keys: FixedInput
var _link: MovementLink
var _rejected: int = 0
## Metres that the last route has reached.
var _highest: float = 0.0
var _random: RandomNumberGenerator = RandomNumberGenerator.new()


func before() -> void:
	Engine.time_scale = HURRY
	Engine.physics_ticks_per_second *= HURRY


func after() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second /= HURRY


func before_test() -> void:
	_level = auto_free(KITCHEN.instantiate())
	add_child(_level)
	_player = auto_free(_scene().instantiate())
	_keys = FixedInput.new()
	_link = auto_free(DeafLink.new())
	_link.received.connect(_check)
	add_child(_link)
	_player.add_child(_keys)
	add_child(_player)
	_random.seed = 7


## The body to test.
func _scene() -> PackedScene:
	return PLAYER


func _is_held_at(place: Vector3) -> bool:
	return _player.probe.is_held_at(place)


func _start(place: Vector3) -> void:
	_player.teleport(place)
	if not _player.is_local:
		_player.start(1, _link, _keys)
	await get_tree().physics_frame
	await get_tree().physics_frame


func _check(_player_id: int, state: MovementState) -> void:
	if not _player.sync.find_problem(state).is_empty():
		_rejected += 1


## Presses keys at random and gives the validator what the host would receive.
func _count_rejected(jitter: float, loss: float) -> int:
	const STEPS: int = 900
	const STEP: float = 1.0 / 60.0
	var arrival: Array[float] = [0.0]
	_player.sync.clock = func() -> float: return arrival[0]
	_player.sync.start_checking(_player.global_position)
	_rejected = 0
	var standing: MovementState = _player.state_at(0.0)
	var highest: float = 0.0
	for step: int in STEPS:
		if step % 20 == 0:
			_keys.keys.direction = Vector2(_random.randf_range(-1.0, 1.0), 1.0)
			_keys.keys.wants_sprint = _random.randf() < 0.5
			_keys.keys.wants_crouch = _random.randf() < 0.2
			_keys.turn(Vector2(_random.randf_range(-1.5, 1.5), 0.0))
		_keys.keys.wants_jump = _random.randf() < 0.3
		await get_tree().physics_frame
		var state: MovementState = _player.state_at((step + 1) * STEP)
		highest = maxf(highest, state.position.y)
		if _player.is_on_floor():
			standing = state
		if step % STEPS_PER_MESSAGE != 0 or _random.randf() < loss:
			continue
		# A late message arrives together with the next ones, in order.
		arrival[0] = maxf(arrival[0], step * STEP + _random.randf_range(0.0, jitter))
		_link.sync_movement(
			0,
			state.time,
			state.position,
			state.look,
			state.is_crouched,
			state.is_lit,
			standing.time,
			standing.position
		)
	_highest = highest
	return _rejected


## Here there is nobody to receive the corrections.
class DeafLink:
	extends MovementLink

	func correct(_player_id: int, _place: Vector3) -> void:
		pass
