class_name TestHeightInKitchen
extends KitchenTestSuite
## The check of the height with a real body in the real level: what the keys can do is always
## valid, whatever the network does with the messages.


## From the boxes of the alley to the floor and back, jumping all the time.
func test_no_movement_of_the_keys_is_corrected() -> void:
	await _start(Vector3(20.0, 0.95, 38.0))
	assert_int(await _count_rejected(0.0, 0.0)).is_equal(0)
	assert_float(_highest).is_greater(1.5)
