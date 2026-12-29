class_name TestBones
extends GdUnitTestSuite
## The middle joint of a limb of two bones.

const UPPER: float = 0.3
const LOWER: float = 0.2


func test_the_joint_keeps_the_length_of_both_bones() -> void:
	for target: Vector3 in [Vector3(0.4, 0.0, 0.0), Vector3(0.1, -0.2, 0.2), Vector3(0, -0.45, 0)]:
		var joint: Vector3 = Bones.find_joint(Vector3.ZERO, target, UPPER, LOWER, Vector3.BACK)
		assert_float(joint.length()).is_equal_approx(UPPER, 0.001)
		assert_float(joint.distance_to(target)).is_equal_approx(LOWER, 0.001)


func test_the_joint_goes_to_its_side() -> void:
	var target: Vector3 = Vector3(0.0, -0.4, 0.0)
	for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD]:
		var joint: Vector3 = Bones.find_joint(Vector3.ZERO, target, UPPER, LOWER, side)
		assert_float(joint.dot(side)).is_greater(0.05)


## Straight if it is too far, and folded if it is too near.
func test_what_it_does_not_reach_does_not_break_it() -> void:
	for metres: float in [0.0001, 0.05, 0.6, 10.0]:
		var target: Vector3 = Vector3.DOWN * metres
		var joint: Vector3 = Bones.find_joint(Vector3.ZERO, target, UPPER, LOWER, Vector3.RIGHT)
		assert_bool(joint.is_finite()).is_true()
		assert_float(joint.length()).is_equal_approx(UPPER, 0.001)
