class_name MatchStep
extends RefCounted
## Development: something that a character does in MatchRoute or in AbilityRoute.

enum Action { WALK, WAIT, GRAB, RESCUE, USE }

var action: Action
## The beat that ends it. WALK ends when it arrives.
var until: int
var place: Vector3


func _init(what: Action, last_beat: int, where: Vector3 = Vector3.ZERO) -> void:
	action = what
	until = last_beat
	place = where


## As x and z.
func corner() -> Vector2:
	return Vector2(place.x, place.z)
