class_name TestGrabRules
extends GdUnitTestSuite
## The four conditions of the grab (GDD §5.2), with real bodies and real walls.

const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")
const NEAR: float = 0.01

var _balance: BalanceConfig = GameConfig.balance


func test_it_reaches_the_distance_of_the_table() -> void:
	var target: PlayerBase = await _add(Vector3.FORWARD)
	for margin: float in [0.0, _balance.grab_latency_margin]:
		var reach: float = _balance.grab_range + margin
		target.position = Vector3.FORWARD * (reach - NEAR)
		assert_str(GrabRules.find_problem(Vector3.ZERO, 0.0, target, margin)).is_empty()
		target.position = Vector3.FORWARD * (reach + NEAR)
		assert_str(GrabRules.find_problem(Vector3.ZERO, 0.0, target, margin)).is_equal(
			GrabRules.TOO_FAR
		)


## Only the horizontal distance counts: on top of a counter it is as close.
func test_the_height_does_not_make_it_farther() -> void:
	var target: PlayerBase = await _add(Vector3(0.0, 1.5, 0.01 - _balance.grab_range))
	assert_str(GrabRules.find_problem(Vector3.ZERO, 0.0, target)).is_empty()


func test_it_reaches_the_angle_of_the_table_to_each_side() -> void:
	var target: PlayerBase = await _add(Vector3.FORWARD)
	for yaw: float in [0.0, 1.0, -2.5, PI]:
		for side: float in [1.0, -1.0]:
			for beyond: float in [-NEAR, NEAR]:
				var angle: float = deg_to_rad(_balance.grab_half_angle) + beyond
				target.position = Vector3.FORWARD.rotated(Vector3.UP, yaw + side * angle)
				var expected: StringName = GrabRules.OUT_OF_VIEW if beyond > 0.0 else &""
				assert_str(GrabRules.find_problem(Vector3.ZERO, yaw, target)).is_equal(expected)


func test_a_view_that_is_not_a_number_reaches_nobody() -> void:
	var target: PlayerBase = await _add(Vector3.FORWARD)
	assert_str(GrabRules.find_problem(Vector3.ZERO, NAN, target)).is_equal(GrabRules.OUT_OF_VIEW)
	assert_str(GrabRules.find_problem(Vector3.ZERO, INF, target)).is_equal(GrabRules.OUT_OF_VIEW)


## The centre is between the floor of the chef and `grab_max_height`, also when crouched.
func test_it_reaches_the_height_of_the_table() -> void:
	const FLOOR: float = 0.95
	var target: PlayerBase = await _add(Vector3.FORWARD)
	for is_crouched: bool in [false, true]:
		target.set_crouched(is_crouched)
		var height: float = (
			target.data.body_height_crouched if is_crouched else target.data.body_height
		)
		var limits: Dictionary[float, StringName] = {
			-NEAR: GrabRules.WRONG_HEIGHT,
			NEAR: &"",
			_balance.grab_max_height - NEAR: &"",
			_balance.grab_max_height + NEAR: GrabRules.WRONG_HEIGHT,
		}
		for centre: float in limits:
			target.position.y = FLOOR + centre - height * 0.5
			assert_str(GrabRules.find_problem(Vector3.UP * FLOOR, 0.0, target)).is_equal(
				limits[centre]
			)


func test_a_wall_protects_and_furniture_does_not() -> void:
	var target: PlayerBase = await _add(Vector3.FORWARD * 1.5)
	var block: LevelBlock = await _add_block(1.5)
	assert_str(GrabRules.find_problem(Vector3.ZERO, 0.0, target)).is_equal(GrabRules.BEHIND_A_WALL)
	block.collision_layer = CollisionLayers.WORLD_PROPS
	await _steps()
	assert_str(GrabRules.find_problem(Vector3.ZERO, 0.0, target)).is_empty()


## The line is at the height of the ingredient, not at the one of the hands.
func test_a_low_wall_protects_only_who_is_below_its_top() -> void:
	var target: PlayerBase = await _add(Vector3.FORWARD * 1.5)
	await _add_block(0.8)
	assert_str(GrabRules.find_problem(Vector3.ZERO, 0.0, target)).is_equal(GrabRules.BEHIND_A_WALL)
	target.position.y = 0.8
	assert_str(GrabRules.find_problem(Vector3.ZERO, 0.0, target)).is_empty()


func test_it_chooses_the_closest_to_the_centre_of_the_view() -> void:
	# The nearest one is not the most centred, and the most centred one is too far.
	var near: PlayerBase = await _add(Vector3(0.5, 0.0, -0.6))
	var centred: PlayerBase = await _add(Vector3(-0.2, 0.0, -1.7))
	var far: PlayerBase = await _add(Vector3(0.0, 0.0, -3.0))
	var everybody: Array[PlayerBase] = [near, far, centred]
	assert_object(GrabRules.find_target(Vector3.ZERO, 0.0, everybody)).is_same(centred)
	assert_object(GrabRules.find_target(Vector3.ZERO, -0.6, everybody)).is_same(near)
	assert_object(GrabRules.find_target(Vector3.ZERO, PI, everybody)).is_null()


func _add(place: Vector3) -> PlayerBase:
	var player: PlayerBase = auto_free(PLAYER.instantiate())
	player.position = place
	add_child(player)
	await _steps()
	return player


## Between the chef and the ingredient, from the floor.
func _add_block(height: float) -> LevelBlock:
	var block: LevelBlock = auto_free(LevelBlock.new())
	block.size = Vector3(2.0, height, 0.1)
	block.position.z = -0.8
	add_child(block)
	await _steps()
	return block


func _steps() -> void:
	for _step: int in 2:
		await get_tree().physics_frame
