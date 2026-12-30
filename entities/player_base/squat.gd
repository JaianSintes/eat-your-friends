class_name Squat
extends SkeletonModifier3D
## Who crouches squats: its body goes down as it is, without being squashed, with its legs open
## and its hands on the floor. It goes over the animation, that still moves the body a little and
## gives the steps. It is only for the eyes.

## Seconds to go down or to stand up, as the camera.
const DURATION: float = 0.2
## Seconds that the steps take to begin or to stop.
const STEADY: float = 0.1
const BODY: StringName = &"body"
## Of each side, the left one first: what hangs from the body, its middle joint and its end.
const LEGS: Array[Array] = [
	[&"upper_leg_l", &"lower_leg_l", &"foot_l"], [&"upper_leg_r", &"lower_leg_r", &"foot_r"]
]
const ARMS: Array[Array] = [
	[&"upper_arm_l", &"lower_arm_l", &"hand_l"], [&"upper_arm_r", &"lower_arm_r", &"hand_r"]
]
## Part of the step of a foot that the hand of the other side does.
const HAND_STEP: float = 0.7

var pose: SquatPose
var is_walking: bool = false

var _is_down: bool = false
var _steps: float = 0.0


func _ready() -> void:
	active = false
	influence = 0.0


func _process(delta: float) -> void:
	influence = move_toward(influence, 1.0 if _is_down else 0.0, delta / DURATION)
	active = influence > 0.0
	_steps = move_toward(_steps, 1.0 if is_walking else 0.0, delta / STEADY)


func set_down(value: bool) -> void:
	_is_down = value and pose != null


func is_down() -> bool:
	return _is_down


## How much the head is turned by the posture itself, without the animation.
func turned() -> Quaternion:
	var whole: float = 0.0
	if pose != null:
		var bone: int = SeenFromInside.find_head(get_skeleton())
		while bone >= 0:
			whole += pose.leans.get(StringName(get_skeleton().get_bone_name(bone)), 0.0)
			bone = get_skeleton().get_bone_parent(bone)
	return Quaternion(Vector3.RIGHT, -deg_to_rad(whole * influence))


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	var swings: PackedVector3Array = [_swing(skeleton, 0), _swing(skeleton, 1)]
	_lower_body(skeleton)
	for side: int in 2:
		_place_leg(skeleton, side, swings[side])
		if pose.has_hands_down:
			_place_arm(skeleton, side, swings[1 - side] * HAND_STEP)


## How far the animation takes that foot from where it stands.
func _swing(skeleton: Skeleton3D, side: int) -> Vector3:
	var foot: int = Bones.find(skeleton, LEGS[side])[2]
	var way: Vector3 = (
		skeleton.get_bone_global_pose(foot).origin - skeleton.get_bone_global_rest(foot).origin
	)
	return Vector3(0.0, maxf(way.y, 0.0), way.z) * _steps


func _lower_body(skeleton: Skeleton3D) -> void:
	for id: StringName in pose.moves:
		var bone: int = skeleton.find_bone(id)
		var place: Vector3 = skeleton.get_bone_pose_position(bone)
		# The steps do not lift it: there is a lintel over it.
		place.y = minf(place.y, skeleton.get_bone_rest(bone).origin.y)
		skeleton.set_bone_pose_position(bone, place + pose.moves[id])
	for id: StringName in pose.leans:
		var bone: int = skeleton.find_bone(id)
		var lean: Quaternion = Quaternion(Vector3.RIGHT, -deg_to_rad(pose.leans[id]))
		skeleton.set_bone_pose_rotation(bone, lean * skeleton.get_bone_pose_rotation(bone))
	for id: StringName in pose.folds:
		skeleton.set_bone_pose_scale(skeleton.find_bone(id), Vector3(1.0, pose.folds[id], 1.0))


## The legs hang from the root: they go down with the body.
func _place_leg(skeleton: Skeleton3D, side: int, swing: Vector3) -> void:
	var limb: PackedInt32Array = Bones.find(skeleton, LEGS[side])
	var body: int = skeleton.find_bone(BODY)
	var hip: Transform3D = skeleton.get_bone_global_pose(limb[0])
	hip.origin = (
		skeleton.get_bone_global_pose(body)
		* skeleton.get_bone_global_rest(body).affine_inverse()
		* skeleton.get_bone_global_rest(limb[0]).origin
	)
	skeleton.set_bone_global_pose(limb[0], hip)
	Bones.reach(skeleton, limb, _mirror(pose.foot, side) + swing, _mirror(pose.knee, side))
	var foot: Transform3D = skeleton.get_bone_global_pose(limb[2])
	var turn: float = deg_to_rad(pose.foot_turn) * (1.0 if side == 0 else -1.0)
	foot.basis = Basis(Vector3.UP, turn) * skeleton.get_bone_global_rest(limb[2]).basis
	skeleton.set_bone_global_pose(limb[2], foot)


func _place_arm(skeleton: Skeleton3D, side: int, swing: Vector3) -> void:
	var limb: PackedInt32Array = Bones.find(skeleton, ARMS[side])
	Bones.reach(skeleton, limb, _mirror(pose.hand, side) + swing, _mirror(pose.elbow, side))
	var hand: Transform3D = skeleton.get_bone_global_pose(limb[2])
	var fingers: Vector3 = _mirror(pose.fingers, side).normalized()
	hand.basis = Basis(Quaternion(hand.basis.y.normalized(), fingers)) * hand.basis
	skeleton.set_bone_global_pose(limb[2], hand)


## The poses are written for the right side.
func _mirror(place: Vector3, side: int) -> Vector3:
	return Vector3(-place.x, place.y, place.z) if side == 0 else place
