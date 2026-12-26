class_name TestLookChanges
extends GdUnitTestSuite
## How a model goes from one animation to another (GDD §10.4).

const MUSHROOM: CharacterData = preload("res://data/characters/mushroom.tres")
const FRAME: float = 1.0 / 60.0
## Radians, of all the bones together: nobody sees less.
const CLOSE: float = 0.02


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


## Whatever its rate, it takes the same to go from one to another.
func test_a_slow_step_starts_as_soon_as_a_fast_one() -> void:
	for rate: float in [0.25, 1.0, 1.5]:
		var changed: CharacterLook = _create(MUSHROOM)
		changed.play(LookMoves.IDLE)
		_player(changed).advance(0.5)
		changed.play(LookMoves.WALK, rate)
		var steps: int = ceili(CharacterLook.BLEND / FRAME)
		for step: int in steps + 1:
			if step == steps - 3:
				assert_float(_distance(changed, _walking(changed))).is_greater(CLOSE)
			_player(changed).advance(FRAME)
		assert_float(_distance(changed, _walking(changed))).is_less(CLOSE)


## Another one that has always walked, in the same moment of its step.
func _walking(look: CharacterLook) -> CharacterLook:
	var other: CharacterLook = _create(MUSHROOM)
	_player(other).play(LookMoves.WALK)
	_player(other).seek(_player(look).current_animation_position, true)
	return other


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
