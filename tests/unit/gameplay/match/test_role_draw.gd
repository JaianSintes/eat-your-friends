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


func test_the_chef_is_one_of_the_ones_that_want_it() -> void:
	var choices: LobbyChoices = LobbyChoices.new()
	choices.want_chef(20, true)
	assert_array(_chefs(choices)).contains_exactly([20])
	choices.want_chef(40, true)
	choices.want_chef(50, true)
	choices.want_chef(20, false)
	assert_array(_chefs(choices)).contains_exactly_in_any_order([40, 50])


## The one that the chef had goes to somebody that has not chosen.
func test_each_one_has_the_ingredient_that_it_has_chosen() -> void:
	var choices: LobbyChoices = LobbyChoices.new()
	var chosen: Dictionary[int, StringName] = {
		1: &"steak", 20: &"carrot", 30: &"potato", 40: &"mushroom"
	}
	for player_id: int in chosen:
		choices.choose(player_id, chosen[player_id])
	for number: int in SEEDS:
		var characters: Dictionary[int, StringName] = _draw(5, number, true, choices)
		var chef: int = characters.find_key(GameConfig.CHEF)
		for player_id: int in chosen:
			if player_id != chef:
				assert_str(characters[player_id]).is_equal(chosen[player_id])
		if chef != 50:
			assert_str(characters[50]).is_equal(chosen[chef])


func test_who_has_not_chosen_gets_any_of_the_free_ones() -> void:
	var choices: LobbyChoices = LobbyChoices.new()
	choices.want_chef(1, true)
	choices.choose(20, &"carrot")
	var seen: Dictionary[StringName, bool] = {}
	for number: int in SEEDS:
		var characters: Dictionary[int, StringName] = _draw(4, number, true, choices)
		assert_str(characters[20]).is_equal(&"carrot")
		seen[characters[30]] = true
	assert_array(seen.keys()).contains_exactly_in_any_order([&"steak", &"potato", &"mushroom"])


func _chefs(choices: LobbyChoices) -> Array:
	var seen: Dictionary[int, bool] = {}
	for number: int in SEEDS:
		seen[_draw(5, number, true, choices).find_key(GameConfig.CHEF)] = true
	return seen.keys()


func _draw(
	count: int, number: int, has_chef: bool = true, choices: LobbyChoices = LobbyChoices.new()
) -> Dictionary[int, StringName]:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = number
	return RoleDraw.draw(PLAYERS.slice(0, count), choices, has_chef, random)
