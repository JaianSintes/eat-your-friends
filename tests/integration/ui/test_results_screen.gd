class_name TestResultsScreen
extends GdUnitTestSuite

const RESULTS: PackedScene = preload("res://ui/results/results.tscn")
const CAST: Dictionary[int, StringName] = {1: &"chef", 7: &"potato", 9: &"steak"}

var _screen: ResultsScreen


## The engine needs a moment to let go of a sound, and these can be the last tests.
func after() -> void:
	AudioManager.stop_sounds()
	await get_tree().create_timer(0.1).timeout


func before_test() -> void:
	TranslationServer.set_locale("es")
	NetSession.ending.prepare(CAST, func(id: int) -> String: return "Ana" if id == 7 else "")
	_screen = auto_free(RESULTS.instantiate())
	add_child(_screen)


func after_test() -> void:
	NetSession.ending.prepare({}, Callable())
	TranslationServer.set_locale("en")


func test_there_is_a_row_for_each_player_with_its_outcome() -> void:
	assert_bool(_screen.visible).is_false()
	var outcomes: Dictionary[int, StringName] = {
		1: MatchOutcome.BANQUET, 7: MatchOutcome.COOKED, 9: MatchOutcome.ESCAPED
	}
	EventBus.match_finished.emit(outcomes)
	assert_bool(_screen.visible).is_true()
	(
		assert_array(_texts())
		. is_equal(
			[
				"Jugador 1 · tú",
				"Chef",
				"¡Menudo banquete!",
				"Gana",
				"Ana",
				"Patata",
				"Cocinado",
				"",
				"Jugador 3",
				"Filete",
				"Escapó",
				"Gana",
			]
		)
	)


func test_a_match_without_a_chef_says_why_and_has_no_rows() -> void:
	EventBus.match_aborted.emit(MatchEnd.CHEF_LEFT)
	assert_bool(_screen.visible).is_true()
	assert_array(_texts()).is_empty()
	assert_str((_screen.get_node("%Title") as Label).text).is_equal("UI_RESULTS_ABORTED")
	assert_str((_screen.get_node("%Reason") as Label).text).is_equal("UI_REASON_CHEF_LEFT")


func test_the_countdown_starts_with_the_time_of_the_results() -> void:
	EventBus.match_aborted.emit(MatchEnd.CHEF_LEFT)
	_screen._process(0.5)
	var countdown: Label = _screen.get_node("%Countdown")
	var seconds: int = roundi(GameConfig.balance.results_duration)
	assert_str(countdown.text).is_equal("Vuelta a la sala en %d s" % seconds)
	_screen._process(100.0)
	assert_str(countdown.text).is_equal("Vuelta a la sala en 0 s")


func _texts() -> Array[String]:
	var texts: Array[String] = []
	for label: Label in _screen.get_node("%Rows").get_children():
		texts.append(label.text)
	return texts
