class_name EatingArms
extends SkeletonModifier3D
## The chef holds what it eats with both hands, and its head goes to meet each bite. It goes over
## the animation of carrying somebody. It is provisional, until the author approves one of its own.

const ARMS: Array[Array] = [
	[&"upper_arm_l", &"lower_arm_l", &"hand_l"], [&"upper_arm_r", &"lower_arm_r", &"hand_r"]
]
const HEAD: StringName = &"head"
## Metres from the middle of the ingredient to the right hand: under it, for it to be seen. With
## each bite there is less between both hands.
const GRIP: Vector3 = Vector3(0.24, -0.16, 0.04)
const CLOSED: float = 0.65
## Where the right elbow goes: down and out.
const ELBOW: Vector3 = Vector3(1.0, -0.6, 0.0)
## Degrees that the head goes back to open its mouth, and forward while it chews.
const OPEN: float = 9.0
const CHEW: float = 5.0

var meal: Meal


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	var look: Node3D = meal.get_parent()
	var width: float = lerpf(CLOSED, 1.0, meal.scale.x / Meal.SIZE)
	for side: int in 2:
		var out: float = -1.0 if side == 0 else 1.0
		var grip: Vector3 = Vector3(GRIP.x * out * width, GRIP.y, GRIP.z)
		var hand: Vector3 = look.to_global(meal.position + grip)
		var elbow: Vector3 = Vector3(ELBOW.x * out, ELBOW.y, ELBOW.z)
		Bones.stretch(skeleton, Bones.find(skeleton, ARMS[side]), skeleton.to_local(hand), elbow)
	var head: int = skeleton.find_bone(HEAD)
	var lean: float = deg_to_rad(OPEN * meal.nearness() - CHEW * meal.chewing())
	var turn: Quaternion = Quaternion(Vector3.RIGHT, lean)
	skeleton.set_bone_pose_rotation(head, turn * skeleton.get_bone_pose_rotation(head))
