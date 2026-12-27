class_name TestOwnHands
extends GdUnitTestSuite
## The hands that each player sees of itself (GDD §10.2).

const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")
const INGREDIENT: PackedScene = preload("res://entities/player_base/player_base.tscn")
const LOOPS: Array[StringName] = [
	LookMoves.IDLE,
	LookMoves.WALK,
	LookMoves.SPRINT,
	LookMoves.FALL,
	LookMoves.USE,
	LookMoves.CARRIED,
	LookMoves.MARINATE,
	LookMoves.ROLL,
	LookMoves.DASH,
	OwnHands.HOLD,
]
const ONCE: Array[StringName] = [
	LookMoves.JUMP,
	LookMoves.LAND,
	LookMoves.GRABBED,
	LookMoves.RESCUED,
	LookMoves.PLANT,
	LookMoves.LOOK_FAR,
]
const CHEF_LOOPS: Array[StringName] = [
	LookMoves.IDLE,
	LookMoves.WALK,
	LookMoves.FALL,
	LookMoves.CARRY,
	LookMoves.CARRY_WALK,
	LookMoves.SMELL,
]
const CHEF_ONCE: Array[StringName] = [LookMoves.GRAB, LookMoves.MISS, LookMoves.PLACE]

var _link: MovementLink


func before_test() -> void:
	_link = auto_free(MovementLink.new())
	add_child(_link)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(60.0, 1.0, 60.0)
	var ground: StaticBody3D = auto_free(StaticBody3D.new())
	ground.collision_layer = CollisionLayers.WORLD
	ground.position.y = -0.5
	ground.add_child(shape)
	add_child(ground)


func test_every_character_has_hands_with_their_animations() -> void:
	for id: StringName in GameConfig.CHARACTERS:
		var is_chef: bool = id == GameConfig.CHEF
		var loops: Array[StringName] = CHEF_LOOPS if is_chef else LOOPS
		var hands: Node3D = auto_free(GameConfig.characters[id].hands.instantiate())
		var player: AnimationPlayer = hands.find_children("*", "AnimationPlayer", true, false)[0]
		for move: StringName in loops + (CHEF_ONCE if is_chef else ONCE):
			assert_bool(player.has_animation(move)).override_failure_message(move).is_true()
			var repeats: bool = player.get_animation(move).loop_mode == Animation.LOOP_LINEAR
			assert_bool(repeats).override_failure_message(move).is_equal(loops.has(move))


## In front of the walls, and without a shadow: nobody else has hands in the air.
func test_only_the_own_ones_are_seen() -> void:
	var other: PlayerBase = _add(INGREDIENT, Vector3(3.0, 0.0, 0.0), false)
	assert_array(_meshes(other)).is_empty()
	var own: PlayerBase = _add(INGREDIENT, Vector3.ZERO, true)
	assert_bool(own.visual.visible).is_false()
	assert_array(_meshes(own)).has_size(1)
	for mesh: MeshInstance3D in _meshes(own):
		assert_int(mesh.cast_shadow).is_equal(GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		var material: ShaderMaterial = mesh.material_override
		for part: ShaderMaterial in [material, material.next_pass]:
			assert_float(part.get_shader_parameter("z_clip_scale")).is_less(1.0)


func test_they_do_what_the_player_does() -> void:
	var body: PlayerBase = _add(INGREDIENT, Vector3.ZERO, true)
	assert_str(await _see(body)).is_equal(LookMoves.IDLE)
	_keys(body).direction = Vector2(0.0, 1.0)
	assert_str(await _see(body)).is_equal(LookMoves.WALK)
	_keys(body).wants_crouch = true
	assert_str(await _see(body)).is_equal(LookMoves.WALK)
	_keys(body).direction = Vector2.ZERO
	assert_str(await _see(body)).is_equal(LookMoves.IDLE)
	body.interactor.is_using = true
	assert_str(await _see(body)).is_equal(LookMoves.USE)
	body.interactor.is_using = false
	body.interactor.is_carrying_item = true
	assert_str(await _see(body)).is_equal(OwnHands.HOLD)
	var chef: PlayerBase = _add(CHEF, Vector3(0.0, 0.0, 5.0), false)
	body.captivity.be_carried(chef)
	assert_str(await _see(body)).is_equal(LookMoves.GRABBED)


func test_the_ones_of_the_chef_carry_somebody() -> void:
	var chef: PlayerBase = _add(CHEF, Vector3.ZERO, true)
	var prey: PlayerBase = _add(INGREDIENT, Vector3(0.0, 0.0, 5.0), false)
	assert_str(await _see(chef)).is_equal(LookMoves.IDLE)
	prey.captivity.be_carried(chef)
	assert_str(await _see(chef)).is_equal(LookMoves.GRAB)
	await _wait(30)
	assert_str(await _see(chef)).is_equal(LookMoves.CARRY)
	# It falls from the furniture, and it does not let go when it lands.
	chef.teleport(Vector3.UP * 2.0)
	for _step: int in 60:
		await _wait(1)
		assert_str(chef.hands.animation()).is_equal(LookMoves.CARRY)
	assert_bool(chef.is_on_floor()).is_true()
	prey.captivity.be_placed(Vector3(3.0, 0.0, 3.0))
	assert_str(await _see(chef)).is_equal(LookMoves.PLACE)


## It falls from the furniture, and it has no landing.
func test_the_chef_lands_with_its_hands_down() -> void:
	var chef: PlayerBase = _add(CHEF, Vector3.UP * 2.0, true)
	assert_str(await _see(chef)).is_equal(LookMoves.FALL)
	for _step: int in 60:
		await _wait(1)
		assert_array([LookMoves.FALL, LookMoves.IDLE]).contains([chef.hands.animation()])
	assert_str(chef.hands.animation()).is_equal(LookMoves.IDLE)


## An object has no hands, and neither has who is out of the match.
func test_sometimes_there_are_none() -> void:
	var body: PlayerBase = _add(INGREDIENT, Vector3.ZERO, true)
	await _wait(2)
	assert_bool(body.hands.is_visible_in_tree()).is_true()
	body.is_disguised = true
	await _wait(2)
	assert_bool(body.hands.is_visible_in_tree()).is_false()
	# What it did then is not left for later.
	body.visual.do_once(LookMoves.RESCUED)
	await _wait(2)
	body.is_disguised = false
	assert_str(await _see(body)).is_equal(LookMoves.IDLE)
	assert_bool(body.hands.is_visible_in_tree()).is_true()
	body.captivity.be_out(Captivity.ESCAPED)
	await _wait(2)
	assert_bool(body.hands.is_visible_in_tree()).is_false()


func _add(scene: PackedScene, place: Vector3, is_local: bool) -> PlayerBase:
	var body: PlayerBase = auto_free(scene.instantiate())
	add_child(body)
	body.global_position = place
	var source: FixedInput = null
	if is_local:
		source = FixedInput.new()
		body.add_child(source)
	body.start(1 if scene == CHEF else 2, _link, source)
	return body


func _keys(body: PlayerBase) -> PlayerIntent:
	return (body.input as FixedInput).keys


func _meshes(body: PlayerBase) -> Array[Node]:
	return body.hands.find_children("*", "MeshInstance3D", true, false)


func _wait(frames: int) -> void:
	for _frame: int in frames:
		await get_tree().physics_frame
		await get_tree().process_frame


## What the hands do after a moment.
func _see(body: PlayerBase) -> StringName:
	await _wait(10)
	return body.hands.animation()
