class_name TestGameConfig
extends GdUnitTestSuite

const APPROVED: Array[String] = [
	"EventBus", "GameConfig", "SteamService", "NetSession", "AudioManager", "SceneRouter"
]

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


func test_missing_resources_are_reported_with_their_path() -> void:
	var problems: PackedStringArray = _load_data("res://tests/none")
	assert_array(problems).has_size(10)
	assert_str(problems[0]).contains("res://tests/none/balance/balance_config.tres")


func test_an_invalid_resource_is_reported_with_its_path() -> void:
	var folder: String = create_temp_dir("invalid_data")
	DirAccess.make_dir_recursive_absolute(folder.path_join("balance"))
	ResourceSaver.save(BalanceConfig.new(), folder.path_join("balance/balance_config.tres"))
	var problems: PackedStringArray = _load_data(folder)
	assert_str(problems[0]).contains("balance_config.tres: chef_spawn_min_path_distance")


func test_an_ingredient_without_captures_does_not_pass_as_a_chef() -> void:
	var folder: String = create_temp_dir("no_captures")
	DirAccess.make_dir_recursive_absolute(folder.path_join("characters"))
	var steak: CharacterData = load("res://data/characters/steak.tres").duplicate()
	steak.captures_to_eliminate = 0
	ResourceSaver.save(steak, folder.path_join("characters/steak.tres"))
	var problems: PackedStringArray = _load_data(folder)
	assert_str("\n".join(problems)).contains("steak.tres: captures_to_eliminate")


func test_only_approved_autoloads_are_registered() -> void:
	for property: Dictionary in ProjectSettings.get_property_list():
		var setting: String = property["name"]
		if setting.begins_with("autoload/"):
			assert_array(APPROVED).contains([setting.trim_prefix("autoload/")])


func _load_data(folder: String) -> PackedStringArray:
	return _config.call("load_data", folder)


func test_missing_texts_are_reported() -> void:
	assert_array(GameConfig.load_texts("res://tests")).has_size(GameConfig.LANGUAGES.size())


func test_a_release_never_starts_a_small_match() -> void:
	assert_bool(GameConfig.debug_allow_small_matches).is_true()
	assert_bool(GameConfig.allows_small_matches(true)).is_true()
	assert_bool(GameConfig.allows_small_matches(false)).is_false()
