class_name BodyProbe
extends RefCounted
## What surrounds the body of a player in some place, for the checks of the host (TECH_SPEC
## §7.4). It moves nothing.

## Parts of the radius of the body: enough to notice the edge of a box on which it still
## stands, up to the 45 degrees that the engine counts as floor.
const SUPPORT_WIDTH: float = 0.85
const SUPPORT_DROP: float = 0.35
## Metres, and how many times: enough to tell a body that falls from one that settles.
const FALL_STEP: float = 0.03
const FALL_STEPS: int = 4
const DEEPEST_FALL: float = 100.0
## Solid bodies that are looked at in one place.
const MAX_SOLIDS: int = 16

var _body: PlayerBase


func _init(body: PlayerBase) -> void:
	_body = body


## Whether the level holds this body there. A wall at its side does not hold it: the sphere is
## narrower than the body, and it hangs a bit below its feet.
func is_held_at(place: Vector3) -> bool:
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = _body.data.body_radius * SUPPORT_WIDTH
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform.origin = place + Vector3.UP * _body.data.body_radius * (1.0 - SUPPORT_DROP)
	query.collision_mask = CollisionLayers.WORLD
	query.exclude = [_body.get_rid()]
	if not _body.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
		return true
	return not _would_fall_from(place)


## Whether somebody solid could be pushing it there: the chef an ingredient, or the other way
## round. Each machine sees the others in the past, so what they run in that time counts.
func is_by_somebody(place: Vector3) -> bool:
	return not _characters_at(place, GameConfig.fastest_speed() * HeightValidator.DELAY).is_empty()


## Whether a solid character stops who moves that way. What is behind stops nobody.
func is_somebody_ahead(motion: Vector3) -> bool:
	for other: PlayerBase in _characters_at(_body.global_position + motion, 0.0):
		var way: Vector3 = other.global_position - _body.global_position
		if way.dot(Vector3(motion.x, 0.0, motion.z)) > 0.0:
			return true
	return false


## Horizontal way to stop overlapping with the closest solid character, or zero.
func find_way_out() -> Vector3:
	var deepest: Vector3 = Vector3.ZERO
	for other: PlayerBase in _characters_at(_body.global_position, 0.0):
		var away: Vector3 = _body.global_position - other.global_position
		away.y = 0.0
		var depth: float = _body.data.body_radius + other.data.body_radius - away.length()
		if away.is_zero_approx():
			# In the same place any side is good, but it has to be the opposite for each one.
			away = Vector3.RIGHT if _body.player_id > other.player_id else Vector3.LEFT
		if depth > deepest.length():
			deepest = away.normalized() * depth
	return deepest


func _characters_at(place: Vector3, margin: float) -> Array[PlayerBase]:
	var column: CylinderShape3D = CylinderShape3D.new()
	column.radius = _body.data.body_radius + margin
	column.height = height()
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = column
	query.transform.origin = place + Vector3.UP * column.height * 0.5
	query.collision_mask = _body.solid_characters
	var found: Array[PlayerBase] = []
	for hit: Dictionary in _body.get_world_3d().direct_space_state.intersect_shape(query):
		var other: PlayerBase = hit["collider"]
		if other != _body:
			found.append(other)
	return found


## Between a box and a wall the body can be held by its sides, with nothing below. The engine
## counts it as floor, so here it is let go, to see whether it goes down.
func _would_fall_from(place: Vector3) -> bool:
	var body: Transform3D = Transform3D(Basis.IDENTITY, place)
	var hit: KinematicCollision3D = KinematicCollision3D.new()
	for _step: int in FALL_STEPS:
		var motion: Vector3 = Vector3.DOWN * FALL_STEP
		for _slide: int in _body.max_slides:
			if not _body.test_move(body, motion, hit):
				body.origin += motion
				break
			body.origin += hit.get_travel()
			motion = hit.get_remainder().slide(hit.get_normal())
	return place.y - body.origin.y > FALL_STEP * FALL_STEPS * 0.5


## Whether the body is out of walls and furniture. It is as narrow as the sphere that looks for
## the support: so that one only finds what is really below. The other characters do not count:
## with the delay, two bodies can overlap. A gate does not count for who can cross it.
func fits_at(place: Vector3) -> bool:
	for solid: Node in _solids_at(place):
		var gate: Gate = Gate.of(solid)
		if gate == null or not gate.lets_through(_body):
			return false
	return true


## Whether the body is now inside that solid one, and not only against it.
func is_inside(solid: Node) -> bool:
	return solid in _solids_at(_body.global_position)


func _solids_at(place: Vector3) -> Array[Node]:
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = _body.data.body_radius * SUPPORT_WIDTH
	capsule.height = (
		_body.data.body_height_crouched - _body.data.body_radius * (1.0 - SUPPORT_WIDTH) * 2.0
	)
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.transform.origin = place + Vector3.UP * _body.data.body_height_crouched * 0.5
	query.collision_mask = CollisionLayers.WORLD
	var space: PhysicsDirectSpaceState3D = _body.get_world_3d().direct_space_state
	var solids: Array[Node] = []
	for hit: Dictionary in space.intersect_shape(query, MAX_SOLIDS):
		solids.append(hit["collider"])
	return solids


## Whether there is a floor below, at any distance: who crosses the last one has none.
func is_over_ground(place: Vector3) -> bool:
	var from: Vector3 = place + Vector3.UP * _body.data.body_height_crouched * 0.5
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from, from + Vector3.DOWN * DEEPEST_FALL, CollisionLayers.WORLD
	)
	return not _body.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## In its current posture.
func height() -> float:
	return _body.data.body_height_crouched if _body.is_crouched else _body.data.body_height
