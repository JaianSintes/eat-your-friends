class_name TestMatchHelp
extends GdUnitTestSuite
## When the match shows the card of the role and the panel of the tasks. The local player is the
## number 1.

const MATCH: PackedScene = preload("res://gameplay/match/match.tscn")

var _scene: MatchScene
var _card: RoleScreen
var _panel: TaskPanel


func before_test() -> void:
	var cast: Dictionary[int, StringName] = {5: &"potato", 1: &"carrot", 9: &"chef"}
	NetSession.set("_characters", cast)
	NetSession.ending.prepare(cast, func(_id: int) -> String: return "")
	_scene = auto_free(MATCH.instantiate())
	add_child(_scene)
	_card = _scene.get_node("%RoleScreen")
	_panel = _scene.get_node("%TaskPanel")


func after_test() -> void:
	Input.action_release(TaskPanel.ACTION)
	var nobody: Dictionary[int, StringName] = {}
	NetSession.set("_characters", nobody)
	NetSession.ending.prepare(nobody, Callable())


func test_the_card_is_the_one_of_the_player_and_can_be_closed_when_all_have_loaded() -> void:
	var title: Label = _card.get_node("%Card").get_node("%Title")
	assert_str(title.text).is_equal("CHARACTER_CARROT")
	_card._process(RoleScreen.READ_SECONDS)
	assert_bool(_card.visible).is_true()
	NetSession.everybody_loaded.emit()
	_card._process(0.0)
	assert_bool(_card.visible).is_false()


## GDD §8.5: who watches does not see the HUD of the match.
func test_who_is_out_sees_neither() -> void:
	NetSession.everybody_loaded.emit()
	EventBus.ingredient_escaped.emit(5)
	assert_bool(_is_panel_open()).is_true()
	assert_bool(_card.visible).is_true()
	EventBus.ingredient_escaped.emit(1)
	assert_bool(_is_panel_open()).is_false()
	assert_bool(_card.visible).is_false()


func test_the_results_take_both_away() -> void:
	NetSession.everybody_loaded.emit()
	assert_bool(_is_panel_open()).is_true()
	EventBus.match_aborted.emit(MatchEnd.CHEF_LEFT)
	assert_bool(_is_panel_open()).is_false()
	assert_bool(_card.visible).is_false()


## With its key held.
func _is_panel_open() -> bool:
	Input.action_press(TaskPanel.ACTION)
	if _panel.is_processing():
		_panel._process(0.0)
	return _panel.visible
