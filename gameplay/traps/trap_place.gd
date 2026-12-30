class_name TrapPlace
extends RefCounted
## Where the chef can put a trap (GDD §7.6). Its machine shows it, and the host decides it.

const TOO_NEAR: StringName = &"near"
const NO_ROOM: StringName = &"no_room"
## Groups of the doors that the ingredients escape through, and of the trapdoor.
const EXITS: StringName = &"exit_door"
const HATCHES: StringName = &"hatch"


## On the floor in front of a chef with its feet there.
static func find(chef: PlayerBase, feet: Vector3, yaw: float) -> Vector3:
	var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, yaw)
	way *= GameConfig.balance.trap_place_distance
	var ground: ItemGround = ItemGround.new(chef.get_world_3d())
	var middle: Vector3 = feet + Vector3.UP * chef.data.body_height_crouched * 0.5
	return ground.find_landing(ground.find_room(middle, way))


## Why it cannot be there, or empty.
static func find_problem(chef: PlayerBase, place: Vector3) -> StringName:
	var tree: SceneTree = chef.get_tree()
	var least: float = GameConfig.balance.trap_min_distance
	for post: StationPost in StationPost.find_all(tree):
		if _flat(post.seat_place() - place).length() < least:
			return TOO_NEAR
	for exit: LevelBlock in tree.get_nodes_in_group(EXITS):
		if _distance_to(exit, place) < least:
			return TOO_NEAR
	for hatch: Node3D in tree.get_nodes_in_group(HATCHES):
		if _flat(hatch.global_position - place).length() < least:
			return TOO_NEAR
	for gap: LevelBlock in tree.get_nodes_in_group(LevelGaps.TOPS):
		if _distance_to(gap, place) < GameConfig.balance.trap_radius:
			return NO_ROOM
	return &"" if ItemGround.new(chef.get_world_3d()).can_be_reached(place) else NO_ROOM


## Whether who goes from one place to the other steps on what is there. Over it, in the air, no.
static func is_stepped_on(place: Vector3, from: Vector3, to: Vector3) -> bool:
	return is_near(place, Geometry3D.get_closest_point_to_segment(place, from, to))


static func is_near(place: Vector3, other: Vector3) -> bool:
	var radius: float = GameConfig.balance.trap_radius
	return _flat(other - place).length() < radius and absf(other.y - place.y) < radius


## Along the floor, to the nearest part of that wall or door.
static func _distance_to(block: LevelBlock, place: Vector3) -> float:
	var half: Vector3 = block.size * 0.5
	var there: Vector3 = block.to_local(place)
	var nearest: Vector3 = there.clamp(-half, half)
	return _flat(there - nearest).length()


static func _flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0.0, way.z)
