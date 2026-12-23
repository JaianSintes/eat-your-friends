class_name TestChefInKitchen
extends KitchenTestSuite
## The check of the movement of the chef, with its real body in the real level.

const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")


## Up and down the ramps of the dock and of the stage, falling from them, and between furniture.
func test_no_movement_of_the_keys_is_corrected() -> void:
	for start: Vector3 in [Vector3(29, 0.95, 28.6), Vector3(3, 0.65, 3), Vector3(24, 0, 18.8)]:
		await _start(start)
		assert_int(await _count_rejected(0.0, 0.0)).is_equal(0)


func test_nor_with_messages_that_arrive_late_or_never() -> void:
	for start: Vector3 in [Vector3(29, 0.95, 28.6), Vector3(3, 0.65, 3)]:
		await _start(start)
		assert_int(await _count_rejected(0.15, 0.1)).is_equal(0)


## Modified clients: they stay in the air, or climb to a table, a shelf or the roof.
func test_a_chef_that_does_not_walk_goes_back() -> void:
	const START: Vector3 = Vector3(5.0, 0.0, 9.0)
	const LONGEST: float = 1.0
	await _start(START)
	var sync: MovementSync = _player.sync
	var now: Array[float] = [0.0]
	sync.clock = func() -> float: return now[0]
	for height: float in [0.3, 0.6, 1.0, 1.6, 3.8]:
		now[0] = 0.0
		sync.start_checking(START)
		var last_accepted: float = 0.0
		for _message: int in 300:
			now[0] += 1.0 / MovementSync.SENDS_PER_SECOND
			var place: Vector3 = START + Vector3.UP * height
			if sync.check(MovementState.create(now[0], place, Vector2.ZERO, false)):
				last_accepted = now[0]
		(
			assert_float(last_accepted)
			. override_failure_message("at %.1f m for %.1f s" % [height, last_accepted])
			. is_less(LONGEST if height < 0.5 else 0.01)
		)


func _scene() -> PackedScene:
	return CHEF
