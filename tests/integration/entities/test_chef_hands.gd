class_name TestChefHands
extends GdUnitTestSuite
## The same key of the chef grabs, and takes objects when there is nobody to grab (GDD §7.4).

const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")
const ID: int = 1
const PREY: int = 7

var _chef: Chef
var _keys: FixedInput
var _object: Interactable
var _prey: int = Chef.NOBODY
## What it has asked for, in order.
var _asked: Array[StringName] = []


func before_test() -> void:
	_asked.clear()
	_prey = Chef.NOBODY
	var ground: LevelBlock = auto_free(LevelBlock.new())
	ground.size = Vector3(20.0, 1.0, 20.0)
	ground.position.y = -1.0
	add_child(ground)
	_chef = auto_free(CHEF.instantiate())
	_keys = FixedInput.new()
	_chef.add_child(_keys)
	add_child(_chef)
	var link: MovementLink = auto_free(MovementLink.new())
	add_child(link)
	_chef.start(ID, link, _keys)
	_chef.find_prey = func() -> int: return _prey
	_chef.grab_pressed.connect(func() -> void: _asked.append(&"grab"))
	_chef.interactor.pressed.connect(
		func(_what: Interactable, _point: Vector3, _count: int) -> void: _asked.append(&"take")
	)
	_object = _add_object(Interactable.CHEF)
	await _steps(3)


func test_without_anybody_to_grab_it_takes_the_object() -> void:
	assert_object(_chef.interactor.target).is_same(_object)
	await _press()
	assert_array(_asked).is_equal([&"take"])


func test_with_somebody_to_grab_the_object_waits() -> void:
	_prey = PREY
	await _press()
	assert_array(_asked).is_equal([&"grab"])


## The prey is already in its arms, and the key is still held.
func test_that_press_is_only_to_grab() -> void:
	_prey = PREY
	_keys.keys.wants_grab = true
	_keys.keys.holds_grab = true
	await _steps(2)
	_prey = Chef.NOBODY
	await _steps(5)
	assert_array(_asked).is_equal([&"grab"])
	_keys.keys.holds_grab = false
	await _steps(2)
	await _press()
	assert_array(_asked).is_equal([&"grab", &"take"])


func test_without_an_object_it_is_a_grab_that_fails() -> void:
	_object.position.z = 5.0
	await _steps(2)
	await _press()
	assert_array(_asked).is_equal([&"grab"])


func test_the_objects_of_the_ingredients_are_not_for_it() -> void:
	_object.roles = Interactable.INGREDIENT
	await _steps(2)
	assert_object(_chef.interactor.target).is_null()


## The key is to place who it carries.
func test_with_somebody_in_its_arms_it_does_not_take() -> void:
	_chef.visual.moves.is_loaded = true
	await _steps(2)
	assert_object(_chef.interactor.target).is_null()
	await _press()
	assert_array(_asked).is_equal([&"grab"])


func _press() -> void:
	_keys.keys.wants_grab = true
	_keys.keys.holds_grab = true
	await _steps(2)
	_keys.keys.holds_grab = false
	await _steps(2)


func _add_object(roles: int) -> Interactable:
	var object: Interactable = auto_free(Interactable.new())
	object.id = &"thing"
	object.roles = roles
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = BoxShape3D.new()
	object.add_child(collision)
	object.position = Vector3(0.0, _chef.data.camera_height, -1.5)
	add_child(object)
	return object


func _steps(count: int) -> void:
	for _step: int in count:
		await get_tree().physics_frame
