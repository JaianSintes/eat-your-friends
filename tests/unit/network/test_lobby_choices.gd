class_name TestLobbyChoices
extends GdUnitTestSuite
## What the players choose in the lobby (GDD §2.2).

const FIRST: int = 20
const SECOND: int = 30


func test_the_first_one_keeps_the_ingredient() -> void:
	var choices: LobbyChoices = LobbyChoices.new()
	assert_bool(choices.choose(FIRST, &"steak")).is_true()
	assert_bool(choices.choose(SECOND, &"steak")).is_false()
	assert_str(choices.ingredient_of(SECOND)).is_equal(LobbyChoices.NOTHING)
	assert_int(choices.owner_of(&"steak")).is_equal(FIRST)
	assert_int(choices.owner_of(&"carrot")).is_equal(0)


## Who fails keeps the one that it had.
func test_changing_lets_the_other_one_go() -> void:
	var choices: LobbyChoices = LobbyChoices.new()
	choices.choose(FIRST, &"steak")
	choices.choose(SECOND, &"carrot")
	assert_bool(choices.choose(SECOND, &"steak")).is_false()
	assert_str(choices.ingredient_of(SECOND)).is_equal(&"carrot")
	assert_bool(choices.choose(FIRST, &"potato")).is_true()
	assert_bool(choices.choose(SECOND, &"steak")).is_true()
	assert_bool(choices.choose(SECOND, LobbyChoices.NOTHING)).is_true()
	assert_int(choices.owner_of(&"steak")).is_equal(0)


func test_asking_for_the_same_again_is_not_a_failure() -> void:
	var choices: LobbyChoices = LobbyChoices.new()
	assert_bool(choices.choose(FIRST, LobbyChoices.NOTHING)).is_true()
	choices.choose(FIRST, &"steak")
	assert_bool(choices.choose(FIRST, &"steak")).is_true()
	assert_str(choices.ingredient_of(FIRST)).is_equal(&"steak")


func test_only_an_ingredient_can_be_chosen() -> void:
	var choices: LobbyChoices = LobbyChoices.new()
	for wrong: StringName in [GameConfig.CHEF, &"onion"]:
		assert_bool(choices.choose(FIRST, wrong)).is_false()
	assert_str(choices.ingredient_of(FIRST)).is_equal(LobbyChoices.NOTHING)


func test_the_host_is_always_ready() -> void:
	var choices: LobbyChoices = LobbyChoices.new()
	var everybody: PackedInt32Array = [SessionLink.HOST_ID, FIRST, SECOND]
	choices.set_ready(FIRST, true)
	assert_bool(choices.are_ready(everybody)).is_false()
	choices.set_ready(SECOND, true)
	assert_bool(choices.are_ready(everybody)).is_true()
	choices.set_ready(FIRST, false)
	assert_bool(choices.are_ready(everybody)).is_false()


func test_after_a_match_only_ready_is_lost() -> void:
	var choices: LobbyChoices = LobbyChoices.new()
	_fill(choices)
	choices.clear_ready()
	assert_bool(choices.is_ready(FIRST)).is_false()
	assert_bool(choices.wants_chef(FIRST)).is_true()
	assert_str(choices.ingredient_of(FIRST)).is_equal(&"steak")


func test_who_leaves_leaves_nothing() -> void:
	var choices: LobbyChoices = LobbyChoices.new()
	_fill(choices)
	choices.forget(FIRST)
	assert_bool(choices.is_ready(FIRST)).is_false()
	assert_bool(choices.wants_chef(FIRST)).is_false()
	assert_int(choices.owner_of(&"steak")).is_equal(0)


func _fill(choices: LobbyChoices) -> void:
	choices.choose(FIRST, &"steak")
	choices.want_chef(FIRST, true)
	choices.set_ready(FIRST, true)
