extends GdUnitTestSuite
## What the others see of a player: its model, its animations and its cooked look (GDD §6.3,
## §10.3 and §10.4).

const MUSHROOM: CharacterData = preload("res://data/characters/mushroom.tres")
const POTATO: CharacterData = preload("res://data/characters/potato.tres")
const CHEF: CharacterData = preload("res://data/characters/chef.tres")
const CARROT: CharacterData = preload("res://data/characters/carrot.tres")
const STEAK: CharacterData = preload("res://data/characters/steak.tres")
## The ones that have a model.
const MODELLED: Array[CharacterData] = [MUSHROOM, POTATO, CARROT, STEAK]
const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")
const LOOPS: Array[StringName] = [
	LookMoves.IDLE,
	LookMoves.WALK,
	LookMoves.SPRINT,
	LookMoves.CROUCH,
	LookMoves.CROUCH_WALK,
	LookMoves.FALL,
	LookMoves.USE,
	LookMoves.CARRIED,
	LookMoves.MARINATE,
	LookMoves.ROLL,
	LookMoves.DASH,
]
## The ones of the chef, that has its own skeleton.
const CHEF_LOOPS: Array[StringName] = [
	LookMoves.IDLE,
	LookMoves.WALK,
	LookMoves.CROUCH,
	LookMoves.CROUCH_WALK,
	LookMoves.FALL,
	LookMoves.CARRY,
	LookMoves.CARRY_WALK,
	LookMoves.SMELL,
]
const CHEF_ONCE: Array[StringName] = [LookMoves.GRAB, LookMoves.MISS, LookMoves.PLACE]
const ONCE: Array[StringName] = [
	LookMoves.JUMP,
	LookMoves.LAND,
	LookMoves.GRABBED,
	LookMoves.RESCUED,
	LookMoves.PLANT,
	LookMoves.LOOK_FAR,
]
const MOST_TRIANGLES: int = 20000
const LARGEST_TEXTURE: int = 2048
const FRAME: float = 1.0 / 60.0


func test_the_models_keep_the_budget() -> void:
	for scene: PackedScene in _models() + [CHEF.model] as Array[PackedScene]:
		var model: Node3D = auto_free(scene.instantiate())
		var triangles: int = 0
		for node: Node in model.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = (node as MeshInstance3D).mesh
			for surface: int in mesh.get_surface_count():
				triangles += roundi((mesh as ArrayMesh).surface_get_array_index_len(surface) / 3.0)
				var material: BaseMaterial3D = mesh.surface_get_material(surface) as BaseMaterial3D
				if material != null and material.albedo_texture != null:
					assert_int(material.albedo_texture.get_width()).is_less_equal(LARGEST_TEXTURE)
		assert_int(triangles).is_between(1, MOST_TRIANGLES)
		var skeletons: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
		assert_array(skeletons).has_size(1)
		assert_int((skeletons[0] as Skeleton3D).get_bone_count()).is_greater(1)


## The names that the game plays, and which ones go on again and again.
func test_the_models_have_their_animations() -> void:
	for scene: PackedScene in _models():
		_assert_animations(scene, LOOPS, ONCE + LookMoves.REACTIONS)
	_assert_animations(CHEF.model, CHEF_LOOPS, CHEF_ONCE)


func _assert_animations(
	scene: PackedScene, loops: Array[StringName], once: Array[StringName]
) -> void:
	var model: Node3D = auto_free(scene.instantiate())
	var player: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	for id: StringName in loops + once:
		assert_bool(player.has_animation(id)).override_failure_message(id).is_true()
		var repeats: bool = player.get_animation(id).loop_mode == Animation.LOOP_LINEAR
		assert_bool(repeats).override_failure_message(id).is_equal(loops.has(id))


func test_everything_has_the_outline() -> void:
	for data: CharacterData in MODELLED:
		var look: CharacterLook = _create(data)
		for is_cooked: bool in [false, true]:
			if is_cooked:
				look.set_cooked()
			assert_array(look.meshes()).is_not_empty()
			for mesh: MeshInstance3D in look.meshes():
				var outline: ShaderMaterial = mesh.material_override.next_pass
				assert_str(outline.shader.resource_path).ends_with("character_outline.gdshader")


## The cap of the mushroom does not darken its own face: the body and its outline move away in the
## shadow maps.
func test_no_character_gives_a_shadow_to_itself() -> void:
	const SKIPS: String = "if (IN_SHADOW_PASS) {\n\t\tVERTEX = skip_own_shadow("
	var material: ShaderMaterial = load("res://entities/player_base/character_material.tres")
	while material != null:
		assert_str(material.shader.code).contains(SKIPS)
		material = material.next_pass as ShaderMaterial


func test_it_moves_as_fast_as_it_goes() -> void:
	var look: CharacterLook = _create(MUSHROOM)
	assert_str(_animation_at(look, 0.0)).is_equal(LookMoves.IDLE)
	assert_str(_animation_at(look, MUSHROOM.crouch_speed)).is_equal(LookMoves.WALK)
	assert_str(_animation_at(look, MUSHROOM.walk_speed)).is_equal(LookMoves.WALK)
	assert_str(_animation_at(look, MUSHROOM.sprint_speed)).is_equal(LookMoves.SPRINT)
	assert_str(_animation_at(look, 0.0)).is_equal(LookMoves.IDLE)


## Each call would blend it with itself, in every frame.
func test_the_same_animation_is_not_asked_for_again() -> void:
	var look: CharacterLook = _create(MUSHROOM)
	var player: AnimationPlayer = look.find_children("*", "AnimationPlayer", true, false)[0]
	_animation_at(look, MUSHROOM.walk_speed)
	player.advance(0.2)
	var place: float = player.current_animation_position
	look.play(LookMoves.WALK, 0.5)
	assert_float(player.current_animation_position).is_equal(place)
	player.advance(0.2)
	assert_float(player.current_animation_position).is_equal_approx(place + 0.1, 0.001)


## It has no speed in its data: it changes with its hunger.
func test_the_chef_walks_and_never_sprints() -> void:
	var look: CharacterLook = _create(CHEF)
	assert_str(_animation_at(look, 0.0)).is_equal(LookMoves.IDLE)
	for speed: float in GameConfig.balance.chef_speed_by_phase:
		assert_str(_animation_at(look, speed)).is_equal(LookMoves.WALK)


## To fall, or to go up in the hands of the chef, is not to walk.
func test_going_up_is_not_walking() -> void:
	var look: CharacterLook = _create(MUSHROOM)
	assert_str(_animation_at(look, 5.0, Vector3.UP)).is_equal(LookMoves.IDLE)


func test_a_jump_to_another_place_is_not_a_run() -> void:
	var look: CharacterLook = _create(MUSHROOM)
	_animation_at(look, 0.0)
	look.position.x += 30.0
	look._process(FRAME)
	assert_str(look.animation()).is_not_equal(LookMoves.SPRINT)


## It gets smaller and golden, and its body in the game is the same.
func test_the_cooked_one_is_smaller_and_collides_the_same() -> void:
	for data: CharacterData in MODELLED:
		var player: PlayerBase = auto_free(PLAYER.instantiate())
		player.data = data
		add_child(player)
		var shape: CapsuleShape3D = (player.get_node("Collision") as CollisionShape3D).shape
		var collision: Vector2 = Vector2(shape.radius, shape.height)
		var raw: float = _height_of(player.visual)
		player.visual.set_cooked()
		assert_float(_height_of(player.visual)).is_between(raw * 0.6, raw * 0.95)
		assert_vector(Vector2(shape.radius, shape.height)).is_equal(collision)


func test_it_is_as_high_as_its_body() -> void:
	for data: CharacterData in MODELLED + [CHEF] as Array[CharacterData]:
		var look: CharacterLook = _create(data)
		var height: float = data.body_height
		assert_float(_height_of(look)).is_between(height * 0.9, height * 1.01)
		look.set_height(data.body_height_crouched)
		look._process(CharacterLook.GET_UP)
		height = data.body_height_crouched
		assert_float(_height_of(look)).is_between(height * 0.9, height * 1.01)


## Who is hidden is still hidden when its look changes.
func test_a_hidden_one_stays_hidden() -> void:
	var look: CharacterLook = _create(MUSHROOM)
	look.set_shown(false)
	look.set_cooked()
	assert_bool(look.is_shown()).is_false()
	look.set_shown(true)
	assert_bool(look.is_shown()).is_true()


## The first time only its back is cooked, and the second one all of it (GDD §6.3).
func test_the_steak_is_cooked_in_two_times() -> void:
	var look: CharacterLook = _create(STEAK)
	for scene: PackedScene in [STEAK.half_cooked_model, STEAK.cooked_model, STEAK.cooked_model]:
		look.set_cooked()
		assert_bool(look.is_cooked()).is_true()
		assert_str(look.get_child(0).scene_file_path).is_equal(scene.resource_path)


## The chef has a capsule until it has its model. It stands on its feet and lies on its side.
func test_without_a_model_it_is_a_capsule() -> void:
	var bare: CharacterData = _without_model(CARROT)
	var look: CharacterLook = _create(bare)
	var capsule: MeshInstance3D = look.meshes()[0]
	assert_float(capsule.position.y).is_equal_approx(CARROT.body_height * 0.5, 0.001)
	_lie(look, true)
	assert_float(capsule.position.y).is_equal_approx(CARROT.body_radius, 0.001)
	_lie(look, false)
	look.set_cooked()
	var material: StandardMaterial3D = capsule.material_override
	assert_object(material.albedo_color).is_equal(CharacterLook.COOKED_COLOUR)


## Lying, it is across its way, whatever its player looks at, and it turns as a wheel would.
func test_it_rolls_as_much_as_it_goes() -> void:
	for data: CharacterData in MODELLED + [_without_model(CARROT)]:
		var look: CharacterLook = _create(data)
		var model: Node3D = look.get_child(0)
		_lie(look, true)
		assert_float(absf(model.global_basis.y.normalized().x)).is_equal_approx(1.0, 0.001)
		var way: Vector3 = Vector3.RIGHT
		var quarter: float = data.body_radius * PI * 0.5
		var front: Vector3 = Vector3.ZERO
		for part: int in 10:
			look.position += way * quarter / 10.0
			look.rotation.y += 0.2
			look._process(FRAME)
			if part == 0:
				front = model.global_basis.z.normalized()
			assert_float(model.global_basis.y.normalized().dot(way)).is_equal_approx(0.0, 0.001)
		# In nine tenths of a quarter, what looked up has gone forward.
		var turned: float = front.signed_angle_to(
			model.global_basis.z.normalized(), way.cross(Vector3.DOWN)
		)
		assert_float(turned).is_equal_approx(PI * 0.45, 0.01)
		assert_float(_middle_of(look).y).is_equal_approx(data.body_radius, 0.001)
		# Taken to another place, it does not turn.
		var last: Vector3 = model.global_basis.z
		look.position += Vector3.BACK * 20.0
		look._process(FRAME)
		assert_vector(model.global_basis.z).is_equal_approx(last, Vector3.ONE * 0.001)
		_lie(look, false)
		assert_vector(model.basis.y.normalized()).is_equal_approx(Vector3.UP, Vector3.ONE * 0.001)


## It falls and gets up little by little.
func test_the_posture_changes_without_a_jump() -> void:
	var look: CharacterLook = _create(MUSHROOM)
	var model: Node3D = look.get_child(0)
	for value: bool in [true, false]:
		look.set_lying(value)
		var last: Vector3 = model.basis.y
		for _frame: int in ceili(CharacterLook.GET_UP / FRAME) + 1:
			look._process(FRAME)
			assert_float(model.basis.y.angle_to(last)).is_less(0.25)
			last = model.basis.y
		assert_float(last.angle_to(Vector3.UP)).is_equal_approx(PI * 0.5 if value else 0.0, 0.001)


## Of the body, that is where it turns.
func _middle_of(look: CharacterLook) -> Vector3:
	var model: Node3D = look.get_child(0)
	var from_origin: float = 0.0 if model is MeshInstance3D else look.get("_data").body_height * 0.5
	return model.global_position + model.global_basis.y.normalized() * from_origin - look.position


func _models() -> Array[PackedScene]:
	var scenes: Array[PackedScene] = []
	for data: CharacterData in MODELLED:
		scenes.append_array([data.model, data.cooked_model])
		if data.half_cooked_model != null:
			scenes.append(data.half_cooked_model)
	return scenes


func _without_model(data: CharacterData) -> CharacterData:
	var bare: CharacterData = data.duplicate()
	bare.model = null
	bare.half_cooked_model = null
	bare.cooked_model = null
	return bare


## Until it is all the way down, or up.
func _lie(look: CharacterLook, value: bool) -> void:
	look.set_lying(value)
	look._process(CharacterLook.GET_UP)


func _create(data: CharacterData) -> CharacterLook:
	var look: CharacterLook = auto_free(CharacterLook.new())
	add_child(look)
	look.set_process(false)
	look.start(data)
	return look


## What it plays after half a second at that speed.
func _animation_at(look: CharacterLook, speed: float, way: Vector3 = Vector3.FORWARD) -> StringName:
	for _frame: int in 30:
		look.position += way * speed * FRAME
		look._process(FRAME)
	return look.animation()


func _height_of(look: CharacterLook) -> float:
	var highest: float = 0.0
	for mesh: MeshInstance3D in look.meshes():
		var box: AABB = mesh.global_transform * mesh.get_aabb()
		highest = maxf(highest, box.end.y - look.global_position.y)
	return highest
