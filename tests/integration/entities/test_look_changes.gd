class_name TestLookChanges
extends GdUnitTestSuite
## How a model goes from one animation to another (GDD §10.4).

const MUSHROOM: CharacterData = preload("res://data/characters/mushroom.tres")
const FRAME: float = 1.0 / 60.0
## Radians, of all the bones together: nobody sees less.
const CLOSE: float = 0.02
## Degrees of a bone in one frame. An abrupt change turned some of them almost 40.
const JUMP: float = 14.0


## As the game does. To ask for the same one again would blend it with itself.
func test_asked_for_in_every_frame_it_goes_on() -> void:
	var asked: CharacterLook = _create(MUSHROOM)
	var left: CharacterLook = _create(MUSHROOM)
	for look: CharacterLook in [asked, left]:
		look.play(LookMoves.IDLE)
		_player(look).advance(0.5)
		look.play(LookMoves.WALK)
	for _frame: int in 6:
		asked.play(LookMoves.WALK)
		_player(asked).advance(FRAME)
		_player(left).advance(FRAME)
		assert_float(_distance(asked, left)).is_less(CLOSE)


## Whatever its rate, it takes the same to go from one to another. It is slow at first: who
## starts to walk or stops does it little by little.
func test_a_slow_step_starts_as_soon_as_a_fast_one() -> void:
	for last_rate: float in [0.25, 1.0, 1.5]:
		var changed: CharacterLook = _create(MUSHROOM)
		# Nobody sees it, so it chooses nothing on its own.
		changed.hide()
		changed.play(LookMoves.IDLE)
		_pass(changed, 0.5)
		var steps: int = ceili(CharacterLook.BLEND / FRAME)
		for step: int in steps + 1:
			if step == steps - 3:
				assert_float(_distance(changed, _walking(changed))).is_greater(CLOSE)
			changed.play(LookMoves.WALK, lerpf(0.1, last_rate, float(step) / steps))
			_pass(changed, FRAME)
		assert_float(_distance(changed, _walking(changed))).is_less(CLOSE)


## From standing to walking, and from walking to a limp body, that does not move any more.
func test_no_change_is_a_jump() -> void:
	var look: CharacterLook = _create(MUSHROOM)
	_pass(look, 0.5)
	var last: Array[Quaternion] = _posture(look)
	for frame: int in 120:
		if frame < 60:
			look.position.z -= MUSHROOM.walk_speed * FRAME
		look.set_limp(frame >= 60)
		_pass(look, FRAME)
		var now: Array[Quaternion] = _posture(look)
		for bone: int in now.size():
			assert_float(rad_to_deg(last[bone].angle_to(now[bone]))).is_less(JUMP)
		last = now
	_pass(look, FRAME)
	assert_array(_posture(look)).is_equal(last)


## Knocked down, or watched from inside by a spectator. It is not seen afterwards either.
func test_what_nobody_can_see_is_not_left_for_later() -> void:
	var look: CharacterLook = _create(MUSHROOM)
	for is_knocked_down: bool in [true, false]:
		look.set_limp(is_knocked_down)
		look.visible = is_knocked_down
		look.do_once(LookMoves.PLANT)
		_pass(look, FRAME)
		look.set_limp(false)
		look.show()
		_pass(look, FRAME)
		assert_str(look.animation()).is_equal(LookMoves.IDLE)


func test_the_landing_is_seen_whole() -> void:
	var length: float = _player(_create(MUSHROOM)).get_animation(LookMoves.LAND).length
	assert_float(LookMoves.LANDING).is_equal_approx(length, 0.01)


## Another one that has always walked, in the same moment of its step.
func _walking(look: CharacterLook) -> CharacterLook:
	var other: CharacterLook = _create(MUSHROOM)
	_player(other).play(LookMoves.WALK)
	_player(other).seek(_player(look).current_animation_position, true)
	return other


## That time, for it and for its animation.
func _pass(look: CharacterLook, seconds: float) -> void:
	look._process(seconds)
	_player(look).advance(seconds)


func _posture(look: CharacterLook) -> Array[Quaternion]:
	var bones: Skeleton3D = look.find_children("*", "Skeleton3D", true, false)[0]
	var posture: Array[Quaternion] = []
	for bone: int in bones.get_bone_count():
		posture.append(bones.get_bone_pose_rotation(bone))
	return posture


func _player(look: CharacterLook) -> AnimationPlayer:
	return look.find_children("*", "AnimationPlayer", true, false)[0]


## How different two postures are.
func _distance(one: CharacterLook, other: CharacterLook) -> float:
	var bones: Skeleton3D = one.find_children("*", "Skeleton3D", true, false)[0]
	var others: Skeleton3D = other.find_children("*", "Skeleton3D", true, false)[0]
	var total: float = 0.0
	for bone: int in bones.get_bone_count():
		total += bones.get_bone_pose_rotation(bone).angle_to(others.get_bone_pose_rotation(bone))
	return total


func _create(data: CharacterData) -> CharacterLook:
	var look: CharacterLook = auto_free(CharacterLook.new())
	add_child(look)
	look.set_process(false)
	look.start(data)
	return look
