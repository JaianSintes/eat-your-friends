class_name HoldingArm
extends SkeletonModifier3D
## The right arm reaches for what it has in its hand, wherever that is seen. The arms of these
## characters are short and made of rubber: they stretch.

const LIMB: Array[StringName] = [&"upper_arm_r", &"lower_arm_r", &"hand_r"]
## Seconds to reach for it, and to let the arm go.
const DURATION: float = 0.15
## Where the elbow goes: down and out.
const ELBOW: Vector3 = Vector3(1.0, -0.6, 0.0)

var is_holding: bool = false
## What its place is measured from: the look of the character.
var look: Node3D
var place: Vector3 = Vector3.ZERO


func _ready() -> void:
	active = false
	influence = 0.0


func _process(delta: float) -> void:
	influence = move_toward(influence, 1.0 if is_holding else 0.0, delta / DURATION)
	active = influence > 0.0


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	var limb: PackedInt32Array = []
	for bone: StringName in LIMB:
		limb.append(skeleton.find_bone(bone))
	Bones.stretch(skeleton, limb, skeleton.to_local(look.to_global(place)), ELBOW)
