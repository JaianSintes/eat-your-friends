class_name TestGameConfig
extends GdUnitTestSuite

var _config: Node


func before_test() -> void:
	# A new one: the tests must not change the one of the game.
	var script: GDScript = load("res://autoloads/game_config.gd")
	_config = auto_free(script.new())


func test_the_data_of_the_game_loads_without_problems() -> void:
	assert_array(_load_data("res://data")).is_empty()
	assert_object(_config.get("balance")).is_instanceof(BalanceConfig)
	assert_dict(_config.get("characters")).contains_keys(
		[&"chef", &"mushroom", &"potato", &"carrot", &"steak"]
	)
	assert_dict(_config.get("abilities")).contains_keys(GameConfig.ABILITIES.values())


func _load_data(folder: String) -> PackedStringArray:
	return _config.call("load_data", folder)
