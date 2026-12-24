class_name Stillness
extends RefCounted
## Whether who has to stand still has moved. Its own machine knows it by its keys, and the host
## checks it by its place.

## Metres. Who is further from where it stood has moved, whatever its machine says.
const FURTHEST: float = 0.5

## The keys to walk that were held when it began do not count.
var _has_let_go: bool = false
## Where it stands, once its last steps have arrived.
var _place: Vector3 = Vector3.ZERO
var _until_place: float = 0.0


func start() -> void:
	_has_let_go = false
	_until_place = MovementSync.LONGEST_TRIP


## Only for who stands still, in each physics step.
func is_broken_by(intent: PlayerIntent) -> bool:
	var is_walking: bool = not intent.direction.is_zero_approx()
	if not is_walking:
		_has_let_go = true
	# The jump is not a key that is held: it always comes from now.
	return intent.wants_jump or is_walking and _has_let_go


## Only on the host, in each physics step.
func has_left(place: Vector3, delta: float) -> bool:
	if _until_place > 0.0:
		_until_place -= delta
		_place = place
	return place.distance_to(_place) > FURTHEST
