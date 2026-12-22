class_name TestSessionRoster
extends GdUnitTestSuite

var _roster: SessionRoster


func before_test() -> void:
	_roster = SessionRoster.new()


func test_players_keep_their_order_of_arrival() -> void:
	for player_id: int in [1, 30, 20]:
		_roster.add(player_id)
	assert_array(_roster.ids()).is_equal(PackedInt32Array([1, 30, 20]))


func test_each_player_has_a_name() -> void:
	_roster.add(1, "Ana")
	_roster.add(30)
	assert_str(_roster.name_of(1)).is_equal("Ana")
	assert_str(_roster.name_of(30)).is_empty()
	assert_str(_roster.name_of(7)).is_empty()
	assert_array(_roster.names()).is_equal(PackedStringArray(["Ana", ""]))


func test_a_sixth_player_does_not_fit() -> void:
	for player_id: int in [1, 2, 3, 4, 5]:
		assert_bool(_roster.add(player_id)).is_true()
	assert_bool(_roster.add(6)).is_false()
	assert_array(_roster.ids()).has_size(5)


func test_nobody_enters_twice() -> void:
	_roster.add(1)
	assert_bool(_roster.add(1)).is_false()
	assert_array(_roster.ids()).has_size(1)


func test_who_leaves_makes_room() -> void:
	for player_id: int in [1, 2, 3, 4, 5]:
		_roster.add(player_id)
	assert_bool(_roster.remove(3)).is_true()
	assert_bool(_roster.remove(3)).is_false()
	assert_bool(_roster.add(6)).is_true()


func test_the_list_cannot_be_changed_from_outside() -> void:
	_roster.add(1)
	_roster.ids().append(2)
	assert_bool(_roster.has(2)).is_false()


func test_the_names_are_cleaned() -> void:
	var roster: SessionRoster = SessionRoster.new()
	roster.add(1, " A\nna ")
	assert_str(roster.name_of(1)).is_equal("Ana")
