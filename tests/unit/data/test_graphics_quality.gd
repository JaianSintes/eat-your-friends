class_name TestGraphicsQuality
extends GdUnitTestSuite
## The three qualities of TECH_SPEC §11.2.

## Scale, antialias and whether the flashlight has a shadow.
const EXPECTED: Dictionary[StringName, Array] = {
	&"low": [0.75, Viewport.MSAA_DISABLED, false],
	&"medium": [1.0, Viewport.MSAA_2X, true],
	&"high": [1.0, Viewport.MSAA_4X, true],
}


func after_test() -> void:
	GameConfig.use_quality(&"high")


func test_the_game_starts_with_the_best_one() -> void:
	assert_str(GameConfig.graphics.resource_path).contains("high")


func test_each_one_is_like_the_document() -> void:
	assert_array(GameConfig.QUALITIES).contains_exactly(EXPECTED.keys())
	for id: StringName in GameConfig.QUALITIES:
		GameConfig.use_quality(id)
		var viewport: Viewport = GameConfig.get_viewport()
		var scale: float = EXPECTED[id][0]
		assert_float(viewport.scaling_3d_scale).is_equal_approx(scale, 0.001)
		assert_int(viewport.msaa_3d).is_equal(EXPECTED[id][1])
		assert_bool(GameConfig.graphics.has_flashlight_shadow).is_equal(EXPECTED[id][2])


func test_the_best_one_has_finer_shadows() -> void:
	var sizes: Array[int] = []
	for id: StringName in GameConfig.QUALITIES:
		GameConfig.use_quality(id)
		sizes.append(GameConfig.get_viewport().positional_shadow_atlas_size)
	assert_int(sizes[2]).is_greater(sizes[1])
