class_name TestMatchMusic
extends GdUnitTestSuite
## What the music says to each player (GDD §11.1).

const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")
const INGREDIENT: PackedScene = preload("res://entities/player_base/player_base.tscn")

var _music: MatchMusic
var _chef: Chef
var _ingredient: PlayerBase
var _ears: PlayerBase


func before_test() -> void:
	_music = auto_free(MatchMusic.new())
	add_child(_music)
	_chef = auto_free(CHEF.instantiate())
	add_child(_chef)
	_ingredient = auto_free(INGREDIENT.instantiate())
	add_child(_ingredient)
	_ears = _ingredient


func test_the_tension_grows_with_the_chef() -> void:
	# Distance, whether the chef is crouched, and what is heard.
	var cases: Array[Array] = [
		[20.0, false, 0.0],
		[15.0, false, 0.0],
		[10.5, false, 0.5],
		[6.0, false, 1.0],
		[1.0, false, 1.0],
		[6.0, true, 0.0],
		[4.0, true, 0.5],
		[2.0, true, 1.0],
	]
	for case: Array in cases:
		var distance: float = case[0]
		var is_crouched: bool = case[1]
		var expected: float = case[2]
		assert_float(MatchMusic.tension_at(distance, is_crouched)).is_equal_approx(expected, 0.001)


func test_the_chef_does_not_hear_it_and_who_follows_it_neither() -> void:
	_begin()
	_music._process(0.0)
	assert_float(AudioManager.tension).is_equal(1.0)
	_ears = _chef
	_music._process(0.0)
	assert_float(AudioManager.tension).is_equal(0.0)
	_ears = _ingredient
	_music._process(0.0)
	assert_float(AudioManager.tension).is_equal(1.0)
	_ears = null
	_music._process(0.0)
	assert_float(AudioManager.tension).is_equal(0.0)


func test_the_hunger_is_heard_from_the_last_phase() -> void:
	_begin()
	for phase: StringName in HungerRules.PHASES:
		EventBus.hunger_phase_changed.emit(phase)
		var is_heard: bool = phase == HungerRules.RAVENOUS
		assert_float(AudioManager.hunger).is_equal(1.0 if is_heard else 0.0)


func test_with_the_results_it_calms_down_and_out_of_the_match_it_stops() -> void:
	_begin()
	_music._process(0.0)
	EventBus.hunger_phase_changed.emit(HungerRules.RAVENOUS)
	_music.calm_down()
	assert_array([AudioManager.tension, AudioManager.hunger]).is_equal([0.0, 0.0])
	assert_bool(AudioManager.is_music_on()).is_true()
	remove_child(_music)
	assert_bool(AudioManager.is_music_on()).is_false()
	add_child(_music)


func _begin() -> void:
	_music.begin(func() -> PlayerBase: return _ears, func() -> Chef: return _chef)
