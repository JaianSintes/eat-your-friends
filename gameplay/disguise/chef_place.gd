class_name ChefPlace
extends RefCounted
## Where the chef stands when its Disguise ends (GDD §5.6): on the nearest floor where it fits.
## An ingredient can be on the furniture, or in a gap that is too small for the chef.

## Metres between two places that are tried, how far, and how many around.
const STEP: float = 0.25
const FARTHEST: float = 8.0
const SIDES: int = 16
## Metres that it can fall. Under that there is no level.
const HIGHEST_FALL: float = 10.0
## A body on the floor touches it.
const SKIN: float = 0.05
## Of the normal of a floor. Less is a wall.
const FLATTEST: float = 0.9


## The same place if there is none.
static func find(world: World3D, data: CharacterData, from: Vector3) -> Vector3:
	var ground: ItemGround = ItemGround.new(world)
	for ring: int in ceili(FARTHEST / STEP) + 1:
		var way: Vector3 = Vector3.FORWARD * STEP * ring
		for side: int in 1 if ring == 0 else SIDES:
			var there: Vector3 = from + way.rotated(Vector3.UP, TAU * side / SIDES)
			var place: Vector3 = _find_floor(world, there)
			if place.is_finite() and not ground.is_forbidden(place) and _fits(world, data, place):
				return place
	return from


## The furniture is not a floor. Without any, it is not finite.
static func _find_floor(world: World3D, there: Vector3) -> Vector3:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		there + Vector3.UP * SKIN, there + Vector3.DOWN * HIGHEST_FALL, CollisionLayers.WORLD
	)
	var hit: Dictionary = world.direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		return Vector3.INF
	var normal: Vector3 = hit["normal"]
	var below: CollisionObject3D = hit["collider"]
	var is_floor: bool = below.collision_layer & CollisionLayers.WORLD_WALLS != 0
	return hit["position"] if is_floor and normal.y >= FLATTEST else Vector3.INF


## Standing.
static func _fits(world: World3D, data: CharacterData, place: Vector3) -> bool:
	var body: CapsuleShape3D = CapsuleShape3D.new()
	body.radius = data.body_radius
	body.height = data.body_height
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.transform.origin = place + Vector3.UP * (data.body_height * 0.5 + SKIN)
	query.collision_mask = CollisionLayers.WORLD
	return world.direct_space_state.intersect_shape(query, 1).is_empty()
