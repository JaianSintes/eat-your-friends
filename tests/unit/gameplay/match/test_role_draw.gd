class_name TestRoleDraw
extends GdUnitTestSuite
## Who is the chef and which ingredient is each one (GDD §2.2).

const PLAYERS: PackedInt32Array = [1, 20, 30, 40, 50]
const SEEDS: int = 100


func test_there_is_one_chef_and_no_repeated_ingredient() -> void:
	for count: int in range(2, PLAYERS.size() + 1):
		for number: int in SEEDS:
			var characters: Dictionary[int, StringName] = _draw(count, number)
			assert_array(characters.keys()).contains_exactly(Array(PLAYERS.slice(0, count)))
			var drawn: Dictionary[StringName, bool] = {}
			for character: StringName in characters.values():
				assert_array(GameConfig.CHARACTERS).contains([character])
				drawn[character] = true
			# With the same number of characters as players, none is repeated.
			assert_int(drawn.size()).is_equal(count)
			assert_bool(drawn.has(GameConfig.CHEF)).is_true()


func test_everybody_can_be_anything() -> void:
	var seen: Dictionary[Array, bool] = {}
	for number: int in SEEDS:
		var characters: Dictionary[int, StringName] = _draw(PLAYERS.size(), number)
		for player_id: int in characters:
			seen[[player_id, characters[player_id]]] = true
	assert_int(seen.size()).is_equal(PLAYERS.size() * GameConfig.CHARACTERS.size())


func test_the_same_seed_gives_the_same_draw() -> void:
	assert_dict(_draw(5, 7)).is_equal(_draw(5, 7))


func test_who_plays_alone_is_an_ingredient() -> void:
	for number: int in SEEDS:
		assert_str(_draw(1, number)[PLAYERS[0]]).is_not_equal(GameConfig.CHEF)


func test_a_match_for_development_can_have_no_chef() -> void:
	for number: int in SEEDS:
		var characters: Dictionary[int, StringName] = _draw(PLAYERS.size(), number, false)
		assert_array(characters.values()).has_size(5).not_contains([GameConfig.CHEF])


func _draw(count: int, number: int, has_chef: bool = true) -> Dictionary[int, StringName]:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = number
	return RoleDraw.draw(PLAYERS.slice(0, count), has_chef, random)
