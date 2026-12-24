class_name CornerInput
extends PlayerInput
## Development: what the fixed routes share, to walk from one corner to the next one.
## It decides nothing: it is not a bot.

const CLOSE_ENOUGH: float = 0.35

@onready var _body: PlayerBase = get_parent()


## Corners are x and z.
func _is_at(corner: Vector2, margin: float = CLOSE_ENOUGH) -> bool:
	var here: Vector2 = Vector2(_body.global_position.x, _body.global_position.z)
	return here.distance_to(corner) <= margin


## In a straight line.
func _walk_to(corner: Vector2) -> PlayerIntent:
	_look_at(Vector3(corner.x, _eye().y, corner.y))
	var intent: PlayerIntent = PlayerIntent.new()
	intent.direction = Vector2(0.0, 1.0)
	return intent


func _look_at(place: Vector3) -> void:
	var line: Vector3 = place - _eye()
	var wanted_pitch: float = atan2(line.y, Vector2(line.x, line.z).length())
	turn(Vector2(yaw - atan2(-line.x, -line.z), pitch - wanted_pitch))


func _eye() -> Vector3:
	return _body.head().global_position
