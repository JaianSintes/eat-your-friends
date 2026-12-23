class_name GrabRules
extends RefCounted
## Whether the chef reaches an ingredient with its hands (GDD §5.2). Each reason goes to the log.

const TOO_FAR: StringName = &"too_far"
const OUT_OF_VIEW: StringName = &"out_of_view"
const WRONG_HEIGHT: StringName = &"wrong_height"
const BEHIND_A_WALL: StringName = &"behind_a_wall"


## Empty if the chef, with its feet in `from` and looking to `yaw`, can grab the target.
## `margin` are the metres that the host adds for the delay.
static func find_problem(
	from: Vector3, yaw: float, target: PlayerBase, margin: float = 0.0
) -> StringName:
	var balance: BalanceConfig = GameConfig.balance
	var centre: Vector3 = target.centre()
	var way: Vector2 = Vector2(centre.x - from.x, centre.z - from.z)
	if way.length() > balance.grab_range + margin:
		return TOO_FAR
	# Not a number is never less.
	if not angle_to(from, yaw, target) <= deg_to_rad(balance.grab_half_angle):
		return OUT_OF_VIEW
	var height: float = centre.y - from.y
	if height < 0.0 or height > balance.grab_max_height:
		return WRONG_HEIGHT
	# Furniture does not protect.
	var line: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		Vector3(from.x, centre.y, from.z), centre, CollisionLayers.WORLD_WALLS
	)
	var space: PhysicsDirectSpaceState3D = target.get_world_3d().direct_space_state
	return &"" if space.intersect_ray(line).is_empty() else BEHIND_A_WALL


## The closest one to the centre of the view of those that it reaches, or null.
static func find_target(from: Vector3, yaw: float, candidates: Array[PlayerBase]) -> PlayerBase:
	var best: PlayerBase = null
	var smallest: float = INF
	for candidate: PlayerBase in candidates:
		var angle: float = angle_to(from, yaw, candidate)
		if angle < smallest and find_problem(from, yaw, candidate).is_empty():
			best = candidate
			smallest = angle
	return best


## Radians to either side of the view, without counting the height.
static func angle_to(from: Vector3, yaw: float, target: PlayerBase) -> float:
	var way: Vector2 = Vector2(target.global_position.x - from.x, target.global_position.z - from.z)
	return absf(Vector2(0.0, -1.0).rotated(-yaw).angle_to(way))
