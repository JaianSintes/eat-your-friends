class_name TestLevelGaps
extends KitchenTestSuite
## The ways of the ingredients, with a real body and each of the sizes that it can have (GDD §4.1
## and §8.1).

## Metres from the middle of the wall where it starts, and where it has gone through.
const START: float = 0.9
const THROUGH: float = 0.6
## Physics steps: crouched, it goes about 3 m.
const LONGEST: int = 90


func after() -> void:
	GameConfig.use_ingredient_size(GameConfig.balance.ingredient_size)
	super()


## The level is changed before the first body is there.
func before_test() -> void:
	pass


func test_they_go_through_crouched_and_not_standing() -> void:
	for percent: int in GameConfig.SIZES:
		GameConfig.use_ingredient_size(percent)
		super.before_test()
		LevelGaps.fit(get_tree(), GameConfig.ingredient_size.gap_height)
		var tops: Array[Node] = get_tree().get_nodes_in_group(LevelGaps.TOPS)
		assert_array(tops).is_not_empty()
		for top: LevelBlock in tops:
			for is_crouched: bool in [false, true]:
				(
					assert_bool(await _goes_through(top, is_crouched))
					. override_failure_message("%d %% %s %s" % [percent, top.name, is_crouched])
					. is_equal(is_crouched)
				)
		_player.free()
		_level.free()
		_link.free()


func _goes_through(top: LevelBlock, is_crouched: bool) -> bool:
	var along: Vector3 = Vector3.BACK if top.size.x > top.size.z else Vector3.RIGHT
	var middle: Vector3 = Vector3(top.global_position.x, 0.0, top.global_position.z)
	_keys.keys = PlayerIntent.new()
	_keys.keys.wants_crouch = is_crouched
	_keys.yaw = atan2(-along.x, -along.z)
	await _start(middle - along * START)
	# It crouches before it goes.
	await get_tree().physics_frame
	await get_tree().physics_frame
	_keys.keys.direction = Vector2(0.0, 1.0)
	for _step: int in LONGEST:
		await get_tree().physics_frame
		if (_player.global_position - middle).dot(along) > THROUGH:
			return true
	return false
