class_name TestOwnView
extends GdUnitTestSuite
## What a player sees from the head of its own body (GDD §10.2).

const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")
const INGREDIENT: PackedScene = preload("res://entities/player_base/player_base.tscn")
const INGREDIENTS: Array[StringName] = [&"mushroom", &"potato", &"carrot", &"steak"]
## Degrees around the middle of the view where nothing of its own body can be.
const CLEAR: float = 20.0
## Metres from the place where everybody appears to a wall, in front.
const WALL: float = 0.55
## Parts of each animation where its body is looked at.
const MOMENTS: Array[float] = [0.0, 0.2, 0.4, 0.6, 0.8]

var _link: MovementLink
## Of each frame: where its head is drawn, and where the camera is, in the level.
var _heads: PackedVector3Array = []
var _cameras: Array[Transform3D] = []


func before_test() -> void:
	_heads.clear()
	_cameras.clear()
	_link = auto_free(MovementLink.new())
	add_child(_link)
	_add_box(Vector3(60.0, 1.0, 60.0), Vector3(0.0, -1.0, 0.0))


func after_test() -> void:
	GameConfig.settings.does_view_roll = true


## The hands that only their player saw are gone: it is the same body, without what would be in
## front of the camera.
func test_who_plays_sees_its_own_body_without_its_head() -> void:
	for id: StringName in GameConfig.CHARACTERS:
		var body: PlayerBase = _add(id, true)
		var other: PlayerBase = _add(id, false)
		assert_bool(body.visual.is_visible_in_tree()).is_true()
		var whole: int = DrawnBody.vertices_of(other.visual).size()
		var seen: int = DrawnBody.vertices_of(body.visual).size()
		assert_int(seen).override_failure_message(id).is_between(500, whole - 500)
		for part: StringName in [&"eye_l", &"cap", &"hat", SeenFromInside.HEAD]:
			assert_array(DrawnBody.vertices_of(body.visual, [part])).is_empty()
		for part: StringName in [&"hand_l", &"hand_r", &"foot_l", &"foot_r"]:
			assert_array(DrawnBody.vertices_of(body.visual, [part])).is_not_empty()
		if id != GameConfig.CHEF:
			body.visual.set_cooked()
			assert_array(DrawnBody.vertices_of(body.visual, [&"eye_l"])).is_empty()
		for mesh: MeshInstance3D in body.visual.meshes():
			assert_int(mesh.cast_shadow).is_equal(GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		body.free()
		other.free()


## The match ends in the middle of a frame: its skeleton still moves once more.
func test_out_of_the_level_nothing_follows_its_head() -> void:
	for id: StringName in [&"potato", GameConfig.CHEF]:
		var body: PlayerBase = _add(id, true)
		await _watch(body, 2)
		var times: Array[int] = [0]
		body.view.moved.connect(func() -> void: times[0] += 1)
		var skeleton: Skeleton3D = body.visual.find_children("*", "Skeleton3D", true, false)[0]
		skeleton.set_bone_pose_position(0, Vector3.UP)
		remove_child(body)
		await get_tree().process_frame
		assert_int(times[0]).is_equal(0)
		body.free()


## Standing, it sees from the height of its data: the rest of the game measures from there.
func test_the_camera_goes_where_the_head_goes() -> void:
	for id: StringName in [&"potato", GameConfig.CHEF]:
		var body: PlayerBase = _add(id, true)
		await _watch(body, 20)
		assert_float(_cameras[-1].origin.y).is_equal_approx(body.data.camera_height, 0.05)
		_keys(body).direction = Vector2(0.0, 1.0)
		await _watch(body, 40)
		_assert_together(id)
		_keys(body).wants_crouch = true
		await _watch(body, 40)
		_assert_together(id)
		assert_float(_cameras[-1].origin.y).is_less(body.data.camera_height * 0.8)
		body.free()


## The view moves with the steps, but it goes on looking where its player looks.
func test_the_view_does_not_stay_leaning() -> void:
	var body: PlayerBase = _add(&"steak", true)
	_keys(body).direction = Vector2(0.0, 1.0)
	_keys(body).wants_sprint = true
	await _watch(body, 150)
	var middle: Vector3 = Vector3.ZERO
	var farthest: float = 0.0
	for camera: Transform3D in _cameras.slice(-60):
		middle -= camera.basis.z / 60.0
		farthest = maxf(farthest, rad_to_deg(camera.basis.z.angle_to(Vector3.BACK)))
	assert_float(rad_to_deg(middle.angle_to(Vector3.FORWARD))).is_less(3.0)
	assert_float(farthest).is_between(1.0, 20.0)


## With all its turns: there is no limit. And without them, for who gets dizzy.
func test_who_is_knocked_down_turns_with_its_body() -> void:
	for does_turn: bool in [true, false]:
		GameConfig.settings.does_view_roll = does_turn
		var body: PlayerBase = _add(&"carrot", true)
		await _watch(body, 5)
		body.knockdown.fall(Vector3.RIGHT * 3.5, 13.0)
		body.enter_state(&"Pushed")
		await _watch(body, 30)
		var turned: float = 0.0
		for frame: int in range(1, _cameras.size()):
			var last: Basis = _cameras[frame - 1].basis
			turned += last.get_rotation_quaternion().angle_to(
				_cameras[frame].basis.get_rotation_quaternion()
			)
		var metres: float = absf(body.global_position.x)
		if does_turn:
			assert_float(turned).is_greater(metres / body.data.body_radius * 0.9)
			_assert_together(&"knocked down")
		else:
			assert_float(turned).is_less(0.01)
		body.free()


func test_who_is_carried_or_marinates_sees_from_its_head() -> void:
	var body: PlayerBase = _add(&"mushroom", true)
	var chef: PlayerBase = _add(GameConfig.CHEF, false)
	chef.global_position = Vector3(0.0, 0.0, 3.0)
	body.captivity.be_carried(chef)
	await _watch(body, 60)
	_assert_together(&"carried")
	body.captivity.be_placed(Vector3(2.0, 0.9, 0.0))
	await _watch(body, 30)
	_assert_together(&"marinates")


## Looking ahead, in all that it can do.
func test_its_body_does_not_cover_the_view() -> void:
	for id: StringName in GameConfig.CHARACTERS:
		var body: PlayerBase = _add(id, true)
		await _watch(body, 5)
		var player: AnimationPlayer = (
			body.visual.find_children("*", "AnimationPlayer", true, false)[0]
		)
		body.visual.set_process(false)
		for is_crouched: bool in [false, true]:
			body.visual.set_crouched(is_crouched)
			for animation: StringName in player.get_animation_list():
				if animation.begins_with("crouch") != is_crouched:
					continue
				player.play(animation, 0.0)
				for moment: float in MOMENTS:
					player.seek(player.current_animation_length * moment, true)
					await _watch(body, 2)
					(
						assert_float(_find_nearest_angle(body))
						. override_failure_message("%s %s %s" % [id, animation, moment])
						. is_greater(CLEAR)
					)
		body.free()


## Crouched, its head goes out of the room that the body takes, and lying, to one side.
func test_it_does_not_see_the_other_side_of_a_wall() -> void:
	_add_box(Vector3(20.0, 4.0, 1.0), Vector3(0.0, 0.0, -WALL - 0.5))
	for id: StringName in GameConfig.CHARACTERS:
		var body: PlayerBase = _add(id, true)
		_keys(body).direction = Vector2(0.0, 1.0)
		for is_crouched: bool in [false, true]:
			_keys(body).wants_crouch = is_crouched
			await _watch(body, 40)
			_assert_behind_the_wall(id)
		if id != GameConfig.CHEF:
			for way: Vector3 in [Vector3.RIGHT, Vector3.LEFT]:
				body.knockdown.fall(way, 13.0)
				body.enter_state(&"Pushed")
				await _watch(body, 30)
				_assert_behind_the_wall(id)
				body.knockdown.stop()
		body.free()


## Who is out of the match sees the same as who it follows.
func test_who_watches_sees_the_same() -> void:
	var body: PlayerBase = _add(&"potato", false)
	body.set_watched(true)
	body.set_crouched(true)
	await _watch(body, 40)
	assert_bool((body.head().get_node("Camera") as Camera3D).current).is_true()
	_assert_together(&"watched")
	assert_array(DrawnBody.vertices_of(body.visual, [&"eye_l"])).is_empty()
	# Its model is put on again, and it goes on as it was.
	body.visual.set_limp(true)
	body.set_watched(false)
	assert_bool(body.visual.is_limp()).is_true()
	assert_array(DrawnBody.vertices_of(body.visual, [&"eye_l"])).is_not_empty()
	for mesh: MeshInstance3D in body.visual.meshes():
		assert_int(mesh.cast_shadow).is_equal(GeometryInstance3D.SHADOW_CASTING_SETTING_ON)


## It does the same as the body that the others see.
func test_its_own_body_does_what_its_player_does() -> void:
	var body: PlayerBase = _add(&"potato", true)
	await _watch(body, 10)
	assert_str(body.visual.moves.animation).is_equal(LookMoves.IDLE)
	_keys(body).direction = Vector2(0.0, 1.0)
	await _watch(body, 10)
	assert_str(body.visual.moves.animation).is_equal(LookMoves.WALK)
	_keys(body).direction = Vector2.ZERO
	body.interactor.is_using = true
	await _watch(body, 10)
	assert_str(body.visual.moves.animation).is_equal(LookMoves.USE)
	var chef: PlayerBase = _add(GameConfig.CHEF, true)
	chef.global_position = Vector3(0.0, 0.0, 3.0)
	body.captivity.be_carried(chef)
	await _watch(chef, 10)
	assert_str(body.visual.moves.animation).is_equal(LookMoves.GRABBED)
	assert_str(chef.visual.moves.animation).is_equal(LookMoves.GRAB)


## An object looks from where the rules say, and nothing of its body is seen.
func test_in_disguise_there_is_no_body() -> void:
	var body: PlayerBase = _add(&"mushroom", true)
	await _watch(body, 5)
	body.visual.set_shown(false)
	await _watch(body, 5)
	assert_vector(_cameras[-1].origin).is_equal_approx(
		body.head().global_position, Vector3.ONE * 0.001
	)
	assert_bool(body.visual.is_drawn()).is_false()


func _add(id: StringName, is_local: bool) -> PlayerBase:
	var is_chef: bool = id == GameConfig.CHEF
	var body: PlayerBase = (CHEF if is_chef else INGREDIENT).instantiate()
	body.data = GameConfig.characters[id]
	add_child(body)
	auto_free(body)
	var source: FixedInput = null
	if is_local:
		source = FixedInput.new()
		body.add_child(source)
	body.start(1 if is_local else 2, _link, source)
	return body


func _add_box(size: Vector3, place: Vector3) -> void:
	var box: LevelBlock = auto_free(LevelBlock.new())
	box.size = size
	box.position = place
	add_child(box)


func _keys(body: PlayerBase) -> PlayerIntent:
	return (body.input as FixedInput).keys


## Keeps what is drawn in the next frames.
func _watch(body: PlayerBase, frames: int) -> void:
	_heads.clear()
	_cameras.clear()
	var camera: Camera3D = body.head().get_node("Camera")
	var note: Callable = func() -> void:
		_heads.append(body.to_global(body.visual.head_pose().origin))
		_cameras.append(body.global_transform * body.head().transform * camera.transform)
	body.view.moved.connect(note)
	for _frame: int in frames:
		await get_tree().physics_frame
		await get_tree().process_frame
	body.view.moved.disconnect(note)


func _assert_together(what: StringName) -> void:
	assert_int(_heads.size()).is_greater(5)
	for frame: int in _heads.size():
		(
			assert_float(_heads[frame].distance_to(_cameras[frame].origin))
			. override_failure_message(what)
			. is_less(0.02)
		)


func _assert_behind_the_wall(what: StringName) -> void:
	assert_int(_cameras.size()).is_greater(5)
	for camera: Transform3D in _cameras:
		assert_float(camera.origin.z).override_failure_message(what).is_greater(
			-WALL + OwnView.ROOM - 0.03
		)


## In degrees, from the middle of the view to the nearest part of its body.
func _find_nearest_angle(body: PlayerBase) -> float:
	var camera: Transform3D = _cameras[-1]
	var nearest: float = 180.0
	for vertex: Vector3 in DrawnBody.vertices_of(body.visual):
		nearest = minf(nearest, rad_to_deg((-camera.basis.z).angle_to(vertex - camera.origin)))
	return nearest
