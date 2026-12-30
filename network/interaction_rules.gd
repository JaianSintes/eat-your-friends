class_name InteractionRules
extends RefCounted
## What the host checks before a player uses an object (TECH_SPEC §7.3). Each reason goes to
## the log.

const NOT_PLAYING: StringName = &"not_playing"
const HANDS_FULL: StringName = &"hands_full"
const WRONG_ROLE: StringName = &"wrong_role"
const CAPTURED: StringName = &"captured"
const DISGUISED: StringName = &"disguised"
const KNOCKED_DOWN: StringName = &"knocked_down"
const UNKNOWN_OBJECT: StringName = &"unknown_object"
const NOT_AVAILABLE: StringName = &"not_available"
const NOT_ON_IT: StringName = &"not_on_it"
const TOO_FAR: StringName = &"too_far"
const BEHIND_A_WALL: StringName = &"behind_a_wall"
## Error of the numbers in the point that the client gives.
const POINT_ERROR: float = 0.05


## The objects that the messages could not tell from another one, or from nothing.
static func find_wrong_ids(level: Node) -> Array[Interactable]:
	var ids: Array[StringName] = [&""]
	var wrong: Array[Interactable] = []
	for object: Interactable in level.find_children("*", "Interactable", true, false):
		if ids.has(object.id):
			wrong.append(object)
		ids.append(object.id)
	return wrong


## Empty if everything is right. `point` is where the client says that it points.
static func find_rejection(player: PlayerBase, object: Interactable, point: Vector3) -> StringName:
	# Nobody plays until everybody has loaded.
	if player == null or not player.can_move:
		return NOT_PLAYING
	var problem: StringName = _find_problem_of(player)
	if not problem.is_empty():
		return problem
	if object == null:
		return UNKNOWN_OBJECT
	if not is_for(object, player):
		return WRONG_ROLE
	if not object.is_available_to(player.player_id):
		return NOT_AVAILABLE
	return find_reach_problem(player, object, point)


## The chef in disguise only uses what everybody can: the tasks are not for it, and to eat or to
## cook would give it away.
static func is_for(object: Interactable, player: PlayerBase) -> bool:
	var is_masked: bool = player is Chef and (player as Chef).is_masked()
	return object.is_for(player is Chef) and (not is_masked or object.is_for(false))


## The part that can change while the key is held.
static func find_reach_problem(
	player: PlayerBase, object: Interactable, point: Vector3
) -> StringName:
	var problem: StringName = _find_problem_of(player)
	if not problem.is_empty():
		return problem
	# From the last place that is known, and not from the one that is shown: after a cut in the
	# connection, that one can be much later.
	var lateness: Vector3 = player.sync.latest_place() - player.global_position
	var eye: Vector3 = player.head().global_position + lateness
	# Not a number is never less.
	if not eye.distance_to(point) <= highest_distance(player):
		return TOO_FAR
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	if not _is_on(object, point, space):
		return NOT_ON_IT
	# Furniture does not count: the object can be on it, and the host knows the place a bit late.
	var line: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		eye, point, CollisionLayers.WORLD_WALLS
	)
	return &"" if space.intersect_ray(line).is_empty() else BEHIND_A_WALL


## The last messages can be late or lost: what the player can run in that time is allowed.
static func highest_distance(player: PlayerBase) -> float:
	var lateness: float = SnapshotBuffer.DELAY + 1.0 / MovementSync.SENDS_PER_SECOND
	return GameConfig.balance.interact_ray_length + player.allowed_speed(false) * lateness


## Whatever the object is.
static func _find_problem_of(player: PlayerBase) -> StringName:
	if player.is_disguised:
		return DISGUISED
	if not player.can_use_objects():
		return HANDS_FULL
	if player.knockdown.is_active():
		return KNOCKED_DOWN
	return CAPTURED if player.captivity.is_active() else &""


static func _is_on(object: Interactable, point: Vector3, space: PhysicsDirectSpaceState3D) -> bool:
	var ball: SphereShape3D = SphereShape3D.new()
	ball.radius = POINT_ERROR
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform.origin = point
	query.collision_mask = CollisionLayers.INTERACTABLES
	query.collide_with_areas = true
	query.collide_with_bodies = false
	return space.intersect_shape(query).any(
		func(hit: Dictionary) -> bool: return hit["collider"] == object
	)
