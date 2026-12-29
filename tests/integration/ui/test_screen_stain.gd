class_name TestScreenStain
extends GdUnitTestSuite
## What a tomato leaves on the screen (GDD §7.4).

const STAIN: PackedScene = preload("res://ui/hud/screen_stain.tscn")
const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")
const ID: int = 5

var _stain: ScreenStain
var _eyes: PlayerBase


func before_test() -> void:
	_eyes = auto_free(PLAYER.instantiate())
	add_child(_eyes)
	_eyes.player_id = ID
	_stain = auto_free(STAIN.instantiate())
	add_child(_stain)
	_stain.watch(func() -> PlayerBase: return _eyes)


func test_only_who_is_hit_sees_it_and_it_goes_away() -> void:
	EventBus.player_stained.emit(ID + 1, &"tomato")
	_stain._process(0.01)
	assert_bool(_stain.visible).is_false()
	EventBus.player_stained.emit(ID, &"tomato")
	_stain._process(0.01)
	assert_bool(_stain.visible).is_true()
	assert_float(_stain.fullness()).is_equal(1.0)
	_stain._process(GameConfig.balance.screen_stain_duration - 0.1)
	assert_bool(_stain.visible).is_true()
	assert_float(_stain.fullness()).is_less(0.5)
	_stain._process(0.1)
	assert_bool(_stain.visible).is_false()


## Both have something inside, so that nobody sees blood (GDD §6.4).
func test_each_object_has_its_colours() -> void:
	var tomato: ItemData = GameConfig.items[&"tomato"]
	var egg: ItemData = GameConfig.items[&"egg"]
	assert_bool(tomato.stain.is_equal_approx(egg.stain)).is_false()
	for item: ItemData in [tomato, egg]:
		assert_int(item.stain_cores).is_greater(0)
		assert_bool(item.stain_core.is_equal_approx(item.stain)).is_false()


## Who is out of the match looks through the eyes of another.
func test_who_changes_of_eyes_leaves_it() -> void:
	EventBus.player_stained.emit(ID, &"egg")
	_stain._process(0.01)
	assert_bool(_stain.visible).is_true()
	_eyes.player_id = ID + 1
	_stain._process(0.01)
	assert_bool(_stain.visible).is_false()
	_eyes = null
	_stain._process(0.01)
	assert_bool(_stain.visible).is_false()


func test_with_the_results_on_the_screen_there_is_none() -> void:
	EventBus.player_stained.emit(ID, &"tomato")
	_stain.stop()
	_stain._process(0.0)
	assert_bool(_stain.visible).is_false()


## The menu is over it, and the mouse goes through.
func test_it_does_not_catch_the_mouse() -> void:
	assert_int(_stain.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
