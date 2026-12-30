class_name ItemGround
extends RefCounted
## Where an object can stay in the level (GDD §7.4). The open furniture does not count: when
## somebody closes it, there would be nothing under the object (GDD §7.5).

## Group of the areas where it cannot stay: getting there needs a task.
const FORBIDDEN: StringName = &"no_items"
## Metres that it can fall. Under that there is no level.
const HIGHEST_FALL: float = 10.0
## A body on the floor touches it, and walls are never exact.
const SKIN: float = 0.05
## Metres and number of the sides from which somebody can take it, if nobody fits on top of it.
const BESIDE: float = 0.7
const SIDES: int = 8
## Metres over its place where it is touched to take it.
const MIDDLE: float = 0.15

var _space: PhysicsDirectSpaceState3D


func _init(world: World3D) -> void:
	_space = world.direct_space_state


## The floor or the furniture under that place. Without any, the same place.
func find_landing(place: Vector3) -> Vector3:
	var from: Vector3 = place + Vector3.UP * SKIN
	var hit: Dictionary = _cast(from, from + Vector3.DOWN * HIGHEST_FALL)
	return place if hit.is_empty() else hit["position"]


## The farthest place at that height before a wall or a piece of furniture.
func find_room(from: Vector3, way: Vector3) -> Vector3:
	var hit: Dictionary = _cast(from, from + way + way.normalized() * SKIN)
	if hit.is_empty():
		return from + way
	var wall: Vector3 = hit["position"]
	return wall - way.normalized() * minf(SKIN, wall.distance_to(from))


## An ingredient can be there, or next to it with nothing in between, as beside a counter.
func can_be_reached(place: Vector3) -> bool:
	if place.y > GameConfig.balance.max_standing_height + SKIN or is_forbidden(place):
		return false
	if _can_stand_at(place):
		return true
	var eyes: float = GameConfig.characters[GameConfig.INGREDIENT].camera_height_crouched
	for index: int in SIDES:
		var side: Vector3 = place + Vector3.BACK.rotated(Vector3.UP, TAU * index / SIDES) * BESIDE
		var is_seen: bool = _cast(side + Vector3.UP * eyes, place + Vector3.UP * MIDDLE).is_empty()
		if is_seen and _can_stand_at(side):
			return true
	return false


## There is something under it, an ingredient fits there, and it is not a closed place.
func _can_stand_at(place: Vector3) -> bool:
	var data: CharacterData = GameConfig.characters[GameConfig.INGREDIENT]
	var body: CapsuleShape3D = CapsuleShape3D.new()
	body.radius = data.body_radius - SKIN
	body.height = data.body_height_crouched - SKIN
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.transform.origin = place + Vector3.UP * (body.height * 0.5 + SKIN)
	query.collision_mask = CollisionLayers.WORLD
	return (
		_space.intersect_shape(query).all(_is_open_furniture)
		and not _cast(place + Vector3.UP * SKIN, place + Vector3.DOWN * SKIN).is_empty()
		and not is_forbidden(place)
	)


## Getting there needs a task.
func is_forbidden(place: Vector3) -> bool:
	var query: PhysicsPointQueryParameters3D = PhysicsPointQueryParameters3D.new()
	query.position = place + Vector3.UP * SKIN
	query.collision_mask = CollisionLayers.TRIGGERS
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for hit: Dictionary in _space.intersect_point(query):
		var area: Area3D = hit["collider"]
		if area.is_in_group(FORBIDDEN):
			return true
	return false


func _cast(from: Vector3, to: Vector3) -> Dictionary:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from, to, CollisionLayers.WORLD
	)
	var hit: Dictionary = _space.intersect_ray(ray)
	while not hit.is_empty() and _is_open_furniture(hit):
		ray.exclude += [hit["rid"]]
		hit = _space.intersect_ray(ray)
	return hit


func _is_open_furniture(hit: Dictionary) -> bool:
	return hit["collider"] is HideoutLeaf
