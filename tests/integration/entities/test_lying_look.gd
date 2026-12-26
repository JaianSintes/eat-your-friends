extends GdUnitTestSuite
## How the model of a player lies, rolls and gets up (GDD §10.4), and who has none yet.

const MUSHROOM: CharacterData = preload("res://data/characters/mushroom.tres")
const POTATO: CharacterData = preload("res://data/characters/potato.tres")
const CARROT: CharacterData = preload("res://data/characters/carrot.tres")
const STEAK: CharacterData = preload("res://data/characters/steak.tres")
const FRAME: float = 1.0 / 60.0


## Who has no model yet is a capsule. It stands on its feet and lies on its side.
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
	for data: CharacterData in [MUSHROOM, POTATO, CARROT, STEAK, _without_model(CARROT)]:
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
		var last: Vector3 = model.basis.y
		look.set_lying(value)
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
