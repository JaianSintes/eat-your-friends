class_name TestHeldKey
extends GdUnitTestSuite
## The view moves with the own body (GDD §10.2), and that does not let go of what is being used.

const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")
const ID: int = 1

var _player: PlayerBase
var _keys: FixedInput
var _object: Interactable
var _presses: Array[int] = []
var _releases: Array[int] = []


func before_test() -> void:
	_presses.clear()
	_releases.clear()
	var ground: LevelBlock = auto_free(LevelBlock.new())
	ground.size = Vector3(20.0, 1.0, 20.0)
	ground.position.y = -1.0
	add_child(ground)
	_player = auto_free(PLAYER.instantiate())
	_object = _add_object(Vector3(0.0, _player.data.camera_height, -1.5))
	_keys = FixedInput.new()
	_player.add_child(_keys)
	add_child(_player)
	var link: MovementLink = auto_free(MovementLink.new())
	add_child(link)
	_player.start(ID, link, _keys)
	_player.interactor.pressed.connect(
		func(_what: Interactable, _point: Vector3, press: int) -> void: _presses.append(press)
	)
	_player.interactor.released.connect(func() -> void: _releases.append(1))
	await _steps(3)


## To use something moves its head, and the view with it. Looking at any part of an object, near
## its edges too, it is still used until its player looks away or lets the key go.
func test_its_own_body_does_not_let_go() -> void:
	var held: int = 0
	for step: int in range(-12, 13):
		_keys.pitch = deg_to_rad(step)
		await _steps(30)
		if _player.interactor.target != _object:
			continue
		_releases.clear()
		_presses.clear()
		_keys.keys.wants_interact = true
		await _steps(2)
		# At the very edge, its breath is enough to look away just before the press.
		if _presses.is_empty():
			await _let_go()
			continue
		held += 1
		_accept()
		await _steps(40)
		assert_array(_releases).override_failure_message("%d degrees" % step).is_empty()
		assert_object(_player.interactor.target).is_same(_object)
		await _let_go()
	assert_int(held).is_greater(8)


## Who arrives running leans forward: to stop straightens its view.
func test_who_presses_while_it_stops_goes_on() -> void:
	for step: int in [-8, -4, 0, 4, 8]:
		_player.teleport(Vector3(0.0, 0.0, 3.0))
		_keys.pitch = deg_to_rad(step)
		_keys.keys.wants_sprint = true
		_keys.keys.direction = Vector2(0.0, 1.0)
		for _step: int in 90:
			await _steps(1)
			if _player.interactor.target == _object:
				break
		assert_object(_player.interactor.target).is_same(_object)
		_releases.clear()
		_keys.keys.direction = Vector2.ZERO
		_keys.keys.wants_interact = true
		await _steps(2)
		_accept()
		await _steps(40)
		assert_array(_releases).override_failure_message("%d degrees" % step).is_empty()
		await _let_go()


func test_the_mouse_and_the_feet_do() -> void:
	for is_mouse: bool in [true, false]:
		_releases.clear()
		_player.teleport(Vector3.ZERO)
		_keys.yaw = 0.0
		await _steps(10)
		_keys.keys.wants_interact = true
		await _steps(2)
		_accept()
		await _steps(5)
		assert_array(_releases).is_empty()
		if is_mouse:
			_keys.yaw = PI * 0.5
		else:
			_player.teleport(Vector3(2.0, 0.0, 0.0))
		await _steps(3)
		assert_array(_releases).has_size(1)
		await _let_go()


## It takes long to use, like the ones of the tasks.
func _add_object(place: Vector3) -> Interactable:
	var object: Interactable = auto_free(Interactable.new())
	var collision: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3.ONE * 0.5
	collision.shape = box
	object.add_child(collision)
	object.id = &"bell"
	object.hold_time = 5.0
	object.position = place
	add_child(object)
	return object


## The host accepts the last press, and everybody sees its player use it.
func _accept() -> void:
	_object.set_users([ID], [_presses[-1]])
	_player.interactor.is_using = true


func _let_go() -> void:
	_keys.keys.wants_interact = false
	await _steps(2)
	_object.set_users([], [])
	_player.interactor.is_using = false


func _steps(count: int) -> void:
	for _step: int in count:
		await get_tree().physics_frame
	await get_tree().process_frame
