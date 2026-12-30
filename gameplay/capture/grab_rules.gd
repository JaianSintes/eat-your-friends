class_name GrabRules
extends RefCounted
## Whether the chef reaches an ingredient with its hands (GDD §5.2). Each reason goes to the log.

const NOBODY_THERE: StringName = &"nobody_there"
const TOO_FAR: StringName = &"too_far"
const OUT_OF_VIEW: StringName = &"out_of_view"
const WRONG_HEIGHT: StringName = &"wrong_height"
const BEHIND_A_WALL: StringName = &"behind_a_wall"
const INSIDE_FURNITURE: StringName = &"inside_furniture"


## Empty if the chef, with its feet in `from` and looking to `yaw`, can grab the target.
## `margin` are the metres that the host adds for the delay.
static func find_problem(
	from: Vector3, yaw: float, target: PlayerBase, reach: float, margin: float = 0.0
) -> StringName:
	if target.captivity.is_sheltered:
		return INSIDE_FURNITURE
	return find_reach_problem(target.get_world_3d(), from, yaw, target.centre(), margin, reach)


## For the host: why that grab is a miss, or empty. `target` is null if it cannot be grabbed.
static func find_miss(chef: Chef, yaw: float, target: PlayerBase) -> StringName:
	if target == null:
		return NOBODY_THERE
	# The chef is shown a bit in the past, but its last place is already known. The target is
	# used as shown: the chef saw it even later.
	var place: Vector3 = chef.sync.latest_place()
	var margin: float = GameConfig.balance.grab_latency_margin
	return find_problem(place, yaw, target, chef.grab_range(), margin)


## The same for any point: also for the posts of the station, and with less reach for a knife.
## `lowest` are the metres from the feet to the lowest point that is reached.
static func find_reach_problem(
	world: World3D,
	from: Vector3,
	yaw: float,
	centre: Vector3,
	margin: float = 0.0,
	reach: float = GameConfig.balance.grab_range,
	lowest: float = 0.0
) -> StringName:
	var balance: BalanceConfig = GameConfig.balance
	var way: Vector2 = Vector2(centre.x - from.x, centre.z - from.z)
	if way.length() > reach + margin:
		return TOO_FAR
	# Not a number is never less.
	if not angle_to(from, yaw, centre) <= deg_to_rad(balance.grab_half_angle):
		return OUT_OF_VIEW
	var height: float = centre.y - from.y
	if height < lowest or height > balance.grab_max_height:
		return WRONG_HEIGHT
	# Furniture does not protect.
	var line: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		Vector3(from.x, centre.y, from.z), centre, CollisionLayers.WORLD_WALLS
	)
	return &"" if world.direct_space_state.intersect_ray(line).is_empty() else BEHIND_A_WALL


## The closest one to the centre of the view of those that it reaches, or null.
static func find_target(chef: Chef, candidates: Array[PlayerBase]) -> PlayerBase:
	if candidates.is_empty():
		return null
	var centres: Array[Vector3] = []
	for candidate: PlayerBase in candidates:
		centres.append(candidate.centre())
	var index: int = find_most_centred(
		chef.get_world_3d(), chef.global_position, chef.input.yaw, centres, 0.0, chef.grab_range()
	)
	return null if index < 0 else candidates[index]


## Index of the point that is the closest to the centre of the view, or -1 if it reaches none.
static func find_most_centred(
	world: World3D,
	from: Vector3,
	yaw: float,
	centres: Array[Vector3],
	margin: float = 0.0,
	reach: float = GameConfig.balance.grab_range
) -> int:
	var best: int = -1
	var smallest: float = INF
	for index: int in centres.size():
		var angle: float = angle_to(from, yaw, centres[index])
		if angle >= smallest:
			continue
		if find_reach_problem(world, from, yaw, centres[index], margin, reach).is_empty():
			best = index
			smallest = angle
	return best


## Radians to either side of the view, without counting the height.
static func angle_to(from: Vector3, yaw: float, centre: Vector3) -> float:
	var way: Vector2 = Vector2(centre.x - from.x, centre.z - from.z)
	return absf(Vector2(0.0, -1.0).rotated(-yaw).angle_to(way))
