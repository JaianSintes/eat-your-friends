extends GdUnitTestSuite
## The loose arms and legs of who has been knocked down (GDD §4.3).

const PLAYERS: Array[CharacterData] = [
	preload("res://data/characters/mushroom.tres"),
	preload("res://data/characters/potato.tres"),
	preload("res://data/characters/carrot.tres"),
	preload("res://data/characters/steak.tres"),
]
## Bones may bend a bit against the floor, but a hand does not go through it.
const MARGIN: float = 0.02
## Metres from the middle of the body to a wall. The network shows it a bit into it, and only then
## do the limbs reach.
const WALL: float = 0.2
const FRAME: float = 1.0 / 60.0

var _look: CharacterLook
var _skeleton: Skeleton3D
## Of each limb, its three joints in the level, as they were drawn in the last frame.
var _drawn: Array[PackedVector3Array] = []


func test_they_hang_and_keep_their_length() -> void:
	for data: CharacterData in PLAYERS:
		_start(data, 5.0)
		await _frames(2)
		var standing: Array[PackedVector3Array] = _drawn.duplicate(true)
		_look.set_lying(true)
		_look.set_limp(true)
		await _seconds(1.5)
		for limb: int in _drawn.size():
			for joint: int in 2:
				var length: float = standing[limb][joint].distance_to(standing[limb][joint + 1])
				var now: float = _drawn[limb][joint].distance_to(_drawn[limb][joint + 1])
				assert_float(now).is_equal_approx(length, 0.001)
			assert_float(_drawn[limb][2].y).is_less(_drawn[limb][0].y)


## The frame after a long one would throw them away.
func test_after_a_long_frame_they_go_on_at_their_speed() -> void:
	const LONG: float = LimpLimbs.LONGEST_FRAME
	for frames: int in [4, 8, 12, 20]:
		var steady: float = _speed_after(frames, FRAME)
		assert_float(steady).is_greater(0.5)
		assert_float(_speed_after(frames, LONG)).is_less(steady * 1.5)


func test_they_do_not_go_through_the_floor() -> void:
	for data: CharacterData in PLAYERS:
		_start(data, 0.0)
		await _frames(2)
		_look.set_lying(true)
		_look.set_limp(true)
		var went: float = 0.0
		for _frame: int in 90:
			went += 0.02
			_look.position.x = went
			await _frames(1)
			for joints: PackedVector3Array in _drawn:
				assert_float(joints[2].y).is_greater(-MARGIN)


## The Dash throws it against a wall: the body stops, and the limbs go on.
func test_they_do_not_go_through_a_wall() -> void:
	for data: CharacterData in PLAYERS:
		_start(data, 0.0)
		var wall: LevelBlock = auto_free(LevelBlock.new())
		wall.size = Vector3(20.0, 5.0, 1.0)
		wall.position = Vector3(0.0, 0.0, -WALL - 0.5)
		add_child(wall)
		_look.position.z = 2.0
		await _frames(2)
		_look.set_lying(true)
		_look.set_limp(true)
		var deepest: float = 0.0
		for _frame: int in 60:
			_look.position.z = move_toward(_look.position.z, 0.0, 0.1)
			await _frames(1)
			for joints: PackedVector3Array in _drawn:
				deepest = maxf(deepest, -WALL - joints[2].z)
		assert_float(deepest).override_failure_message(data.resource_path).is_less(MARGIN)
		wall.free()


## The eyes close, and afterwards everything is again as the animation says, little by little.
func test_the_pose_comes_back_without_a_jump() -> void:
	_start(PLAYERS[0], 0.0)
	await _frames(2)
	_look.set_limp(true)
	await _frames(60)
	_look.set_limp(false)
	var last: Array[PackedVector3Array] = _drawn.duplicate(true)
	var limbs: LimpLimbs = _skeleton.find_children("*", "LimpLimbs", true, false)[0]
	var frames: int = 0
	while limbs.active and frames < 600:
		await _frames(1)
		frames += 1
		for limb: int in _drawn.size():
			assert_float(_drawn[limb][2].distance_to(last[limb][2])).is_less(0.15)
		last = _drawn.duplicate(true)
	assert_bool(limbs.active).is_false()


## A capsule has no limbs, and it can be knocked down too.
func test_a_capsule_has_none() -> void:
	var look: CharacterLook = auto_free(CharacterLook.new())
	add_child(look)
	var data: CharacterData = PLAYERS[0].duplicate()
	data.model = null
	look.start(data)
	look.set_limp(true)
	assert_bool(look.is_limp()).is_false()


func _start(data: CharacterData, height: float) -> void:
	var ground: LevelBlock = auto_free(LevelBlock.new())
	ground.size = Vector3(20.0, 1.0, 20.0)
	ground.position.y = -1.0
	add_child(ground)
	_look = auto_free(CharacterLook.new())
	add_child(_look)
	_look.start(data)
	_look.position.y = height
	_skeleton = _look.find_children("*", "Skeleton3D", true, false)[0]
	_skeleton.skeleton_updated.connect(_on_skeleton_updated)


## Only here are the bones where they are drawn.
func _on_skeleton_updated() -> void:
	_drawn.clear()
	for limb: Array in LimpLimbs.LIMBS:
		var joints: PackedVector3Array = []
		for bone_name: StringName in limb:
			var pose: Transform3D = _skeleton.get_bone_global_pose(_skeleton.find_bone(bone_name))
			joints.append(_skeleton.global_transform * pose.origin)
		_drawn.append(joints)


## Metres per second of the fastest end of a limb, in the frame that comes after one that lasts
## `delta`.
func _speed_after(frames: int, delta: float) -> float:
	_start(PLAYERS[1], 5.0)
	_look.set_process(false)
	_look.set_lying(true)
	_look._process(CharacterLook.GET_UP)
	_look.set_limp(true)
	var limbs: LimpLimbs = _skeleton.find_children("*", "LimpLimbs", true, false)[0]
	for frame: int in frames + 1:
		limbs._process_modification_with_delta(delta if frame == frames else FRAME)
	var last: Array[PackedVector3Array] = limbs._now.duplicate(true)
	limbs._process_modification_with_delta(FRAME)
	var speed: float = 0.0
	for limb: int in last.size():
		speed = maxf(speed, limbs._now[limb][1].distance_to(last[limb][1]) / FRAME)
	_look.free()
	return speed


## A number of frames would be more or less time in each computer.
func _seconds(duration: float) -> void:
	var passed: float = 0.0
	while passed < duration:
		await get_tree().process_frame
		passed += minf(get_process_delta_time(), LimpLimbs.LONGEST_FRAME)


func _frames(count: int) -> void:
	for _frame: int in count:
		await get_tree().process_frame
