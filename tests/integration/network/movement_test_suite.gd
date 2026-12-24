class_name MovementTestSuite
extends SessionTestSuite
## Sessions with a floor, and what each one sees of the movement of the others.

const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")

var _seen: Array[MovementState] = []
var _places: Array[Vector3] = []


func before_test() -> void:
	super()
	_seen.clear()
	_places.clear()
	_add_floor()
	await get_tree().physics_frame


func _on_seen(player_id: int, state: MovementState, expected_id: int) -> void:
	assert_int(player_id).is_equal(expected_id)
	_seen.append(state)


func _state(time: float, place: Vector3) -> MovementState:
	return MovementState.create(time, place, Vector2.ZERO, false)


func _link(session: Node) -> MovementLink:
	return session.get("movement")


func _id(session: Node) -> int:
	return session.multiplayer.get_unique_id()


## Whether the host accepts that speed on the flat for almost a second, from the origin. It
## moves the clock.
func _can_go_at(speed: float, sync: MovementSync, now: Array[float]) -> bool:
	const STEPS: int = 27
	var corrected: int = sync.corrections
	sync.start_checking(Vector3.ZERO)
	for step: int in STEPS:
		now[0] += 1.0 / MovementSync.SENDS_PER_SECOND
		var way: float = speed * (step + 1) / MovementSync.SENDS_PER_SECOND
		sync.check(_state(now[0], Vector3.RIGHT * way))
	return sync.corrections == corrected


## The character of a client in the machine of the host, which is the one that checks it.
func _add_copy(host: Node, player_id: int) -> PlayerBase:
	var player: PlayerBase = PLAYER.instantiate()
	host.add_child(player)
	player.start(player_id, _link(host), null)
	return player
