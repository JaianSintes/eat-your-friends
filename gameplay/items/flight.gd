class_name Flight
extends RefCounted
## An object in the air. Every machine makes the same one, and the host says where it ends.

## Metres. The things are of any size: this is only to touch.
const RADIUS: float = 0.08
## Seconds. Nothing flies for so long inside the level.
const LONGEST: float = 6.0

var elapsed: float = 0.0
## What it has touched: the place of its centre, and the way out of there. Only if it has.
var stop: Vector3
var normal: Vector3 = Vector3.UP
## Null if it was the level.
var victim: PlayerBase

var _from: Vector3
var _velocity: Vector3
var _gravity: float


func _init(from: Vector3, velocity: Vector3, gravity: float) -> void:
	_from = from
	_velocity = velocity
	_gravity = gravity


func place_at(seconds: float) -> Vector3:
	return _from + _velocity * seconds + Vector3.DOWN * _gravity * seconds * seconds * 0.5


## Goes on without touching that body. True if it ends there.
func advance(space: PhysicsDirectSpaceState3D, delta: float, but: RID) -> bool:
	var ball: SphereShape3D = SphereShape3D.new()
	ball.radius = RADIUS
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.collision_mask = (
		CollisionLayers.WORLD | CollisionLayers.INGREDIENTS | CollisionLayers.CHEF
	)
	query.exclude = [but]
	query.transform.origin = place_at(elapsed)
	query.motion = place_at(elapsed + delta) - place_at(elapsed)
	var parts: PackedFloat32Array = space.cast_motion(query)
	elapsed += delta
	stop = query.transform.origin + query.motion * parts[0]
	if parts[0] >= 1.0:
		return elapsed > LONGEST
	query.transform.origin += query.motion * parts[1]
	query.motion = Vector3.ZERO
	# Touching is not always overlapping.
	query.margin = 0.01
	_look_at_the_hit(space.get_rest_info(query))
	return true


func _look_at_the_hit(hit: Dictionary) -> void:
	if hit.is_empty():
		return
	normal = hit["normal"]
	var body: int = hit["collider_id"]
	victim = instance_from_id(body) as PlayerBase
