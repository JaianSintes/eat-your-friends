class_name TestChefInKitchen
extends KitchenTestSuite
## The check of the movement of the chef, with its real body in the real level.

const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")


## Up and down the ramps of the dock and of the stage, falling from them, and between furniture.
func test_no_movement_of_the_keys_is_corrected() -> void:
	for start: Vector3 in [Vector3(29, 0.95, 28.6), Vector3(3, 0.65, 3), Vector3(24, 0, 18.8)]:
		await _start(start)
		assert_int(await _count_rejected(0.0, 0.0)).is_equal(0)


func _scene() -> PackedScene:
	return CHEF
