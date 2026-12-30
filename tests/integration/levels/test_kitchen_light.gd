class_name TestKitchenLight
extends GdUnitTestSuite
## The light is calculated beforehand (TECH_SPEC §11.2).

const KITCHEN: PackedScene = preload("res://levels/kitchen/kitchen.tscn")


## If this fails, run `python tools/bake_light.py`.
func test_the_light_is_the_one_of_this_level() -> void:
	var level: Node3D = auto_free(KITCHEN.instantiate())
	add_child(level)
	await get_tree().physics_frame
	var light: LevelLight = level.get_node("Lightmap")
	assert_str(light.fingerprint()).is_equal(light.baked_from)
