class_name TestSquat
extends GdUnitTestSuite
## Who crouches squats (GDD §10.2), measured on the vertices as they are drawn.

const PLAYERS: Array[CharacterData] = [
	preload("res://data/characters/mushroom.tres"),
	preload("res://data/characters/potato.tres"),
	preload("res://data/characters/carrot.tres"),
	preload("res://data/characters/steak.tres"),
]
const CHEF: CharacterData = preload("res://data/characters/chef.tres")
## Metres that a shoe or a belly may go into the floor, for a model as tall as one metre.
const MARGIN: float = 0.03
## Of the animation, where it is looked at.
const MOMENTS: Array[float] = [0.0, 0.2, 0.4, 0.6, 0.8]

var _look: CharacterLook
var _skeleton: Skeleton3D
var _squat: Squat
var _range: Vector2
var _joints: Dictionary[StringName, Vector3] = {}


func after_test() -> void:
	GameConfig.use_ingredient_size(GameConfig.balance.ingredient_size)


## Also the ones that have been rescued, and at each size.
func test_nothing_is_seen_through_the_lintel_of_a_gap() -> void:
	for percent: int in GameConfig.sizes:
		GameConfig.use_ingredient_size(percent)
		for data: CharacterData in PLAYERS:
			for times_cooked: int in 3:
				await _start(data, times_cooked)
				for animation: StringName in [LookMoves.CROUCH, LookMoves.CROUCH_WALK]:
					for moment: float in MOMENTS:
						_draw_at(animation, moment)
						var what: String = (
							"%s %s %s %s"
							% [data.resource_path.get_file(), percent, animation, moment]
						)
						(
							assert_float(_range.y)
							. override_failure_message("%s: %s" % [what, _range])
							. is_less_equal(GameConfig.ingredient_size.gap_height)
						)
						(
							assert_float(_range.x)
							. override_failure_message("%s: %s" % [what, _range])
							. is_greater(-MARGIN * data.model_scale)
						)
				_look.free()


func test_it_opens_its_legs_and_rests_on_its_hands() -> void:
	for data: CharacterData in PLAYERS:
		await _start(data)
		_draw_at(LookMoves.CROUCH, 0.0)
		var apart: float = _joints[&"foot_r"].distance_to(_joints[&"foot_l"])
		var foot: Vector3 = _skeleton.get_bone_global_rest(_skeleton.find_bone(&"foot_r")).origin
		# Twice as much as when it stands.
		assert_float(apart).is_greater(2.0 * 2.0 * foot.x * data.model_scale)
		for hand: StringName in [&"hand_l", &"hand_r"]:
			assert_float(_joints[hand].y).is_less(0.1 * data.body_height)
		_look.free()


## Its hat is a bit over its body in the game: nothing in the kitchen is so low. Its hands stay
## free for who it catches.
func test_the_chef_has_its_own_pose() -> void:
	await _start(CHEF)
	for animation: StringName in [LookMoves.CROUCH, LookMoves.CROUCH_WALK]:
		for moment: float in MOMENTS:
			_draw_at(animation, moment)
			assert_float(_range.y).is_less(CHEF.body_height * 0.8)
			assert_float(_joints[&"eye_l"].y).is_less(CHEF.body_height_crouched)
			assert_float(_range.x).is_greater(-MARGIN * CHEF.body_height)
			assert_float(_joints[&"hand_r"].y).is_greater(0.2)
	_look.free()


## As it walks in the match, also with somebody in its arms.
func test_the_feet_of_who_crouches_go_on_giving_steps() -> void:
	for is_loaded: bool in [false, true]:
		await _start(CHEF)
		_look.moves.is_loaded = is_loaded
		assert_float(_measure_step(0.0)).is_less(0.1)
		assert_float(_measure_step(CHEF.crouch_speed)).is_greater(0.3)
		_look.free()
	# Their legs are short: these are small steps.
	for data: CharacterData in PLAYERS:
		await _start(data)
		assert_float(_measure_step(data.crouch_speed)).is_greater(0.08 * data.model_scale)
		_look.free()


## Only what is soft folds: the leaves of the carrot.
func test_nobody_is_squashed() -> void:
	for data: CharacterData in PLAYERS + ([CHEF] as Array[CharacterData]):
		await _start(data)
		_draw_at(LookMoves.CROUCH, 0.0)
		var scaled: Vector3 = _skeleton.global_basis.get_scale()
		assert_vector(scaled).is_equal_approx(Vector3.ONE * data.model_scale, Vector3.ONE * 0.001)
		assert_array(data.squat.folds.keys()).is_equal([&"cap"] if data == PLAYERS[2] else [])
		_look.free()


func test_it_stands_up_little_by_little_and_the_animation_is_alone_again() -> void:
	await _start(PLAYERS[0])
	_look.set_crouched(false)
	_squat._process(Squat.DURATION * 0.5)
	assert_float(_squat.influence).is_between(0.4, 0.6)
	_squat._process(Squat.DURATION * 0.6)
	assert_bool(_squat.active).is_false()
	_look.free()


## Who rolls or is knocked down is a ball, and squats again if it goes on crouched.
func test_who_is_lying_does_not_squat() -> void:
	await _start(PLAYERS[1])
	_look.set_lying(true)
	assert_bool(_squat.is_down()).is_false()
	_look.set_crouched(true)
	assert_bool(_squat.is_down()).is_false()
	_look.set_lying(false)
	assert_bool(_squat.is_down()).is_true()
	_look.free()


## The one of who is rescued while it is crouched too.
func test_the_cooked_one_squats_at_once() -> void:
	await _start(PLAYERS[3], 1)
	assert_bool(_squat.is_down()).is_true()
	_look.free()


func _start(data: CharacterData, times_cooked: int = 0) -> void:
	_look = CharacterLook.new()
	add_child(_look)
	_look.start(data)
	_look.set_crouched(true)
	for _time: int in times_cooked:
		_look.set_cooked()
	await get_tree().process_frame
	_look.set_process(false)
	_skeleton = _look.find_children("*", "Skeleton3D", true, false)[0]
	_squat = _skeleton.find_children("*", "Squat", true, false)[0]
	_squat._process(Squat.DURATION)
	_squat.set_process(false)


## Metres that its right foot goes forwards and backwards in one second at that speed.
func _measure_step(speed: float) -> float:
	const FRAME: float = 1.0 / 60.0
	var player: AnimationPlayer = _look.find_children("*", "AnimationPlayer", true, false)[0]
	var foot: int = _skeleton.find_bone(&"foot_r")
	var farthest: float = -INF
	var nearest: float = INF
	for frame: int in 90:
		_look.position.z -= speed * FRAME
		_look._process(FRAME)
		_squat._process(FRAME)
		_skeleton.reset_bone_poses()
		player.advance(FRAME)
		_squat._process_modification_with_delta(FRAME)
		var place: float = _skeleton.get_bone_global_pose(foot).origin.z
		# It takes a moment to change of animation.
		if frame >= 30:
			farthest = maxf(farthest, place)
			nearest = minf(nearest, place)
	return (farthest - nearest) * _skeleton.global_basis.get_scale().z


func _draw_at(animation: StringName, part: float) -> void:
	var player: AnimationPlayer = _look.find_children("*", "AnimationPlayer", true, false)[0]
	_skeleton.reset_bone_poses()
	player.play(animation, 0.0)
	player.seek(player.current_animation_length * part, true)
	_squat._steps = 1.0 if animation == LookMoves.CROUCH_WALK else 0.0
	_squat._process_modification_with_delta(0.0)
	_range = DrawnBody.range_of(_look)
	_joints.clear()
	for bone: int in _skeleton.get_bone_count():
		_joints[_skeleton.get_bone_name(bone)] = (
			_skeleton.global_transform * _skeleton.get_bone_global_pose(bone).origin
		)
