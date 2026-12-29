class_name CornerInput
extends PlayerInput
## Development: what the fixed routes share, to walk from one corner to the next one.
## It decides nothing: it is not a bot.

const CLOSE_ENOUGH: float = 0.35
## Metres from a way of the ingredients where it is already crouched.
const GAP_NEARNESS: float = 1.0

@onready var _body: PlayerBase = get_parent()


## Corners are x and z.
func _is_at(corner: Vector2, margin: float = CLOSE_ENOUGH) -> bool:
	var here: Vector2 = Vector2(_body.global_position.x, _body.global_position.z)
	return here.distance_to(corner) <= margin


## In a straight line, and crouched where the ingredients need it.
func _walk_to(corner: Vector2) -> PlayerIntent:
	# From its feet: the eyes go ahead of them, and it would go round the corner for ever.
	_turn_along(Vector3(corner.x, 0.0, corner.y) - _body.global_position * Vector3(1.0, 0.0, 1.0))
	var intent: PlayerIntent = PlayerIntent.new()
	intent.direction = Vector2(0.0, 1.0)
	for gap: Node3D in get_tree().get_nodes_in_group(LevelGaps.TOPS):
		var there: Vector3 = gap.global_position
		if _is_at(Vector2(there.x, there.z), GAP_NEARNESS):
			intent.wants_crouch = true
	return intent


func _look_at(place: Vector3) -> void:
	_turn_along(place - _eye())


func _turn_along(line: Vector3) -> void:
	var wanted_pitch: float = atan2(line.y, Vector2(line.x, line.z).length())
	turn(Vector2(yaw - atan2(-line.x, -line.z), pitch - wanted_pitch))


func _eye() -> Vector3:
	return _body.global_transform * _body.eyes().origin
