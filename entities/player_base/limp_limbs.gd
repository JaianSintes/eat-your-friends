class_name LimpLimbs
extends SkeletonModifier3D
## The arms and legs of who has been knocked down hang loose (GDD §4.3): they stay behind, fall
## and hit the level. It is only for the eyes, and each machine has its own.
##
## Each limb is two sticks that hang from the body: the engine has physical bones, but they are
## bodies of the game, and ten of them for some seconds would be too much for a joke.

## Of the skeleton that the ingredients share: what hangs from the body, its middle joint and its
## end.
const LIMBS: Array[Array] = [
	[&"upper_arm_l", &"lower_arm_l", &"hand_l"],
	[&"upper_arm_r", &"lower_arm_r", &"hand_r"],
	[&"upper_leg_l", &"lower_leg_l", &"foot_l"],
	[&"upper_leg_r", &"lower_leg_r", &"foot_r"],
]
const EYES: Array[StringName] = [&"eye_l", &"eye_r"]
## How much of its height is left to a closed eye.
const CLOSED: float = 0.12
const GRAVITY: float = 12.0
## Part of its speed that a joint keeps after a second.
const KEPT: float = 0.08
## Metres from a joint to what it touches.
const THICKNESS: float = 0.05
## Times that the lengths and the hits are looked at in each frame.
const ROUNDS: int = 3
## Seconds to get the pose back.
const RECOVERY: float = 0.25
## A longer frame would throw them away.
const LONGEST_FRAME: float = 0.05

## Of each limb, in the level: its middle joint and its end, now and in the last frame.
var _now: Array[PackedVector3Array] = []
var _last: Array[PackedVector3Array] = []
## Seconds of the last frame, or 0.0 before the first one. How far a joint went says nothing
## without it.
var _last_delta: float = 0.0
var _is_limp: bool = false


func _ready() -> void:
	active = false


## The limbs start where the animation has them.
func set_limp(value: bool) -> void:
	_is_limp = value
	if value:
		_now.clear()
		_last_delta = 0.0
		influence = 1.0
		active = true


func is_limp() -> bool:
	return _is_limp


func _process_modification_with_delta(delta: float) -> void:
	delta = minf(delta, LONGEST_FRAME)
	if not _is_limp:
		influence = maxf(influence - delta / RECOVERY, 0.0)
		if influence <= 0.0:
			active = false
			return
	var skeleton: Skeleton3D = get_skeleton()
	var is_first: bool = _now.is_empty()
	for index: int in LIMBS.size():
		var bones: PackedInt32Array = _find_bones(skeleton, LIMBS[index])
		if bones.has(-1):
			return
		var joints: PackedVector3Array = []
		for bone: int in bones:
			joints.append(skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin)
		if is_first:
			_now.append(joints.slice(1))
			_last.resize(_now.size())
			_last[index] = _now[index].duplicate()
		_advance(index, joints, delta)
		_turn(skeleton, bones[0], bones[1], _now[index][0])
		_turn(skeleton, bones[1], bones[2], _now[index][1])
	_last_delta = delta
	for eye: StringName in EYES:
		var bone: int = skeleton.find_bone(eye)
		if bone != -1:
			skeleton.set_bone_pose_scale(bone, Vector3(1.0, CLOSED, 1.0))


func _find_bones(skeleton: Skeleton3D, names: Array) -> PackedInt32Array:
	var bones: PackedInt32Array = []
	for bone_name: StringName in names:
		bones.append(skeleton.find_bone(bone_name))
	return bones


## They go on as they went, they fall, and then they stay at their distance and out of the level.
func _advance(index: int, joints: PackedVector3Array, delta: float) -> void:
	var kept: float = pow(KEPT, delta)
	if _last_delta > 0.0:
		kept *= delta / _last_delta
	var moved: PackedVector3Array = [joints[0]]
	for joint: int in 2:
		var now: Vector3 = _now[index][joint]
		var way: Vector3 = (now - _last[index][joint]) * kept
		moved.append(now + way + Vector3.DOWN * GRAVITY * delta * delta)
	var space: PhysicsDirectSpaceState3D = get_skeleton().get_world_3d().direct_space_state
	for _round: int in ROUNDS:
		for joint: int in [1, 2]:
			var length: float = joints[joint - 1].distance_to(joints[joint])
			var from: Vector3 = moved[joint - 1]
			var to: Vector3 = from + from.direction_to(moved[joint]) * length
			moved[joint] = _out_of_the_level(space, from, to)
	_last[index] = _now[index]
	_now[index] = moved.slice(1)


func _out_of_the_level(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Vector3:
	var reach: Vector3 = from.direction_to(to) * THICKNESS
	var line: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from, to + reach, CollisionLayers.WORLD
	)
	var hit: Dictionary = space.intersect_ray(line)
	if hit.is_empty():
		return to
	var place: Vector3 = hit["position"]
	var normal: Vector3 = hit["normal"]
	return to + normal * maxf((place - to).dot(normal) + THICKNESS, 0.0)


## Points a bone to where its child has to be.
func _turn(skeleton: Skeleton3D, bone: int, child: int, target: Vector3) -> void:
	var pose: Transform3D = skeleton.get_bone_global_pose(bone)
	var now: Vector3 = skeleton.get_bone_global_pose(child).origin - pose.origin
	var wanted: Vector3 = skeleton.global_transform.affine_inverse() * target - pose.origin
	if now.is_zero_approx() or wanted.is_zero_approx():
		return
	pose.basis = Basis(Quaternion(now.normalized(), wanted.normalized())) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)
