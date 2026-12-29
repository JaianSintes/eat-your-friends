class_name Bones
extends RefCounted
## What the poses made with code share. Places are in the space of the skeleton.


## The numbers of those bones, with -1 for the ones that the skeleton does not have.
static func find(skeleton: Skeleton3D, names: Array) -> PackedInt32Array:
	var bones: PackedInt32Array = []
	for bone_name: StringName in names:
		bones.append(skeleton.find_bone(bone_name))
	return bones


## Turns a bone until its child is in that direction.
static func aim(skeleton: Skeleton3D, bone: int, child: int, target: Vector3) -> void:
	var pose: Transform3D = skeleton.get_bone_global_pose(bone)
	var now: Vector3 = skeleton.get_bone_global_pose(child).origin - pose.origin
	var wanted: Vector3 = target - pose.origin
	if now.is_zero_approx() or wanted.is_zero_approx():
		return
	pose.basis = Basis(Quaternion(now.normalized(), wanted.normalized())) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)


## Folds a limb of two bones until its end is in that place, or as near as it reaches. Its middle
## joint goes towards `side`.
static func reach(
	skeleton: Skeleton3D, limb: PackedInt32Array, target: Vector3, side: Vector3
) -> void:
	var start: Vector3 = skeleton.get_bone_global_pose(limb[0]).origin
	var middle: Vector3 = skeleton.get_bone_global_pose(limb[1]).origin
	var end: Vector3 = skeleton.get_bone_global_pose(limb[2]).origin
	var upper: float = start.distance_to(middle)
	var lower: float = middle.distance_to(end)
	var joint: Vector3 = find_joint(start, target, upper, lower, side)
	aim(skeleton, limb[0], limb[1], joint)
	aim(skeleton, limb[1], limb[2], target)


## The same for an arm of rubber: if the place is too far, it gets longer.
static func stretch(
	skeleton: Skeleton3D, limb: PackedInt32Array, target: Vector3, side: Vector3
) -> void:
	reach(skeleton, limb, target, side)
	var poses: Array[Transform3D] = []
	for bone: int in limb:
		poses.append(skeleton.get_bone_global_pose(bone))
	var length: float = (
		poses[0].origin.distance_to(poses[1].origin) + poses[1].origin.distance_to(poses[2].origin)
	)
	var factor: float = poses[0].origin.distance_to(target) / length
	if factor <= 1.0:
		return
	var longer: Basis = Basis.from_scale(Vector3(1.0, factor, 1.0))
	for index: int in limb.size():
		var pose: Transform3D = poses[index]
		pose.origin = poses[0].origin + (pose.origin - poses[0].origin) * factor
		if index < 2:
			pose.basis *= longer
		skeleton.set_bone_global_pose(limb[index], pose)


## Where the elbow or the knee is, between two places.
static func find_joint(
	start: Vector3, target: Vector3, upper: float, lower: float, side: Vector3
) -> Vector3:
	var line: Vector3 = target - start
	# Neither longer than the limb nor shorter than it can fold.
	var length: float = clampf(line.length(), absf(upper - lower) + 0.001, upper + lower - 0.001)
	var way: Vector3 = line.normalized()
	var along: float = (upper * upper - lower * lower + length * length) / (2.0 * length)
	var out: float = sqrt(maxf(upper * upper - along * along, 0.0))
	return start + way * along + side.slide(way).normalized() * out
