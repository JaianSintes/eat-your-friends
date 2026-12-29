class_name TestItemGround
extends GdUnitTestSuite
## Where an object can stay without being lost (GDD §7.4).

const SIDES: Array[Vector3] = [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]
const PLACE: Vector3 = Vector3(3.0, 0.0, 3.0)

var _body: CharacterData = GameConfig.characters[GameConfig.INGREDIENT]


func before_test() -> void:
	_add_block(Vector3(200.0, 1.0, 200.0), Vector3(0.0, -1.0, 0.0))


func test_it_falls_to_what_is_below() -> void:
	_add_block(Vector3(1.0, 0.9, 1.0), PLACE)
	await _wait()
	var ground: ItemGround = _ground()
	assert_float(ground.find_landing(PLACE + Vector3.UP * 2.0).y).is_equal_approx(0.9, 0.01)
	assert_float(ground.find_landing(Vector3(0.0, 1.3, 0.0)).y).is_equal_approx(0.0, 0.01)
	# There is nothing out of the level.
	assert_vector(ground.find_landing(Vector3(500.0, 0.0, 0.0))).is_equal(Vector3(500.0, 0.0, 0.0))


func test_a_wall_leaves_less_room() -> void:
	_add_block(Vector3(3.0, 3.0, 0.1), Vector3(0.0, 0.0, -0.5))
	await _wait()
	var ground: ItemGround = _ground()
	var from: Vector3 = Vector3(0.0, 0.3, 0.0)
	assert_vector(ground.find_room(from, Vector3.BACK)).is_equal(from + Vector3.BACK)
	assert_float(ground.find_room(from, Vector3.FORWARD).z).is_between(-0.45, -0.3)


func test_on_the_floor_it_can_be_reached() -> void:
	await _wait()
	assert_bool(_ground().can_be_reached(PLACE)).is_true()
	assert_bool(_ground().can_be_reached(Vector3(500.0, 0.0, 0.0))).is_false()


func test_where_nobody_fits_it_cannot() -> void:
	_add_block(Vector3(2.0, 1.0, 2.0), PLACE + Vector3.UP * _body.body_height_crouched * 0.5)
	await _wait()
	assert_bool(_ground().can_be_reached(PLACE)).is_false()


## Nobody gets up there.
func test_over_the_highest_place_it_cannot() -> void:
	var height: float = GameConfig.balance.max_standing_height
	_add_block(Vector3(3.0, height + 0.1, 3.0), PLACE)
	await _wait()
	assert_bool(_ground().can_be_reached(PLACE + Vector3.UP * (height + 0.1))).is_false()


## The top of the shelves is exactly at that height, and the engine is not exact.
func test_on_the_highest_place_it_can() -> void:
	var height: float = GameConfig.balance.max_standing_height
	_add_block(Vector3(3.0, height, 3.0), PLACE)
	await _wait()
	var landing: Vector3 = _ground().find_landing(PLACE + Vector3.UP * (height + 0.5))
	assert_float(landing.y).is_equal_approx(height, 0.01)
	for error: float in [0.0, 0.001]:
		assert_bool(_ground().can_be_reached(landing + Vector3.UP * error)).is_true()


## The centre of who carried it was over the edge: there it touches the counter.
func test_beside_a_counter_it_can_unless_it_is_enclosed() -> void:
	for side: Vector3 in SIDES:
		# They leave less room than a body needs.
		var away: float = 0.25 + _body.body_radius * 0.7
		_add_block(Vector3(0.5, 0.9, 0.5), PLACE + side * away)
		await _wait()
		# With the fourth one there is no side left.
		assert_bool(_ground().can_be_reached(PLACE)).override_failure_message(str(side)).is_equal(
			side != Vector3.BACK
		)


## There is room for a body at every side, but with a wall in between.
func test_between_thin_walls_it_cannot() -> void:
	for side: Vector3 in SIDES:
		var size: Vector3 = Vector3(0.05, 0.9, 0.4) if side.z == 0.0 else Vector3(0.4, 0.9, 0.05)
		_add_block(size, PLACE + side * 0.175)
	await _wait()
	assert_bool(_ground().can_be_reached(PLACE)).is_false()


## The shelf leaves no room on top, and all its sides are inside a place that is closed.
func test_a_side_in_a_closed_place_does_not_count() -> void:
	_add_block(Vector3.ONE * 0.1, PLACE + Vector3.UP * _body.body_height_crouched * 0.8)
	await _wait()
	assert_bool(_ground().can_be_reached(PLACE)).is_true()
	for side: Vector3 in SIDES:
		_close(PLACE + side * 0.7)
	await _wait()
	assert_bool(_ground().can_be_reached(PLACE)).is_false()


## Although an ingredient could take it from outside.
func test_in_a_closed_place_it_cannot() -> void:
	_close(PLACE)
	await _wait()
	assert_bool(_ground().can_be_reached(PLACE)).is_false()


## Somebody closes the drawer later, and it would stay in the air.
func test_it_does_not_stay_on_open_furniture() -> void:
	var drawer: HideoutLeaf = auto_free(HideoutLeaf.new())
	# Its furniture would keep it.
	auto_free(drawer.touch)
	drawer.be_drawer(Vector3(1.0, 0.7, 1.0), Color.WHITE)
	drawer.position = PLACE + Vector3.FORWARD * 0.5
	add_child(drawer)
	drawer.set_open(true)
	await _wait()
	assert_bool(drawer.is_solid()).is_true()
	assert_float(_ground().find_landing(PLACE + Vector3.UP * 2.0).y).is_equal_approx(0.0, 0.01)
	assert_bool(_ground().can_be_reached(PLACE)).is_true()


func _ground() -> ItemGround:
	return ItemGround.new(get_tree().root.get_world_3d())


## The level is there from the next physics step.
func _wait() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame


func _add_block(size: Vector3, place: Vector3) -> void:
	var block: LevelBlock = auto_free(LevelBlock.new())
	block.size = size
	block.position = place
	add_child(block)


## A cube around that place where the objects cannot stay.
func _close(place: Vector3) -> void:
	var area: Area3D = auto_free(Area3D.new())
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = BoxShape3D.new()
	area.add_child(collision)
	area.collision_layer = CollisionLayers.TRIGGERS
	area.add_to_group(ItemGround.FORBIDDEN)
	area.position = place
	add_child(area)
