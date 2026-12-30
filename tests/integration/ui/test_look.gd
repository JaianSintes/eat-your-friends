class_name TestLook
extends GdUnitTestSuite
## Every screen has the look of the game, and nothing is cut (TECH_SPEC §9.4).

const SCREENS: Array[String] = [
	"menus/main_menu",
	"menus/how_to_play",
	"credits/credits_screen",
	"menus/match_menu",
	"settings/settings_screen",
	"lobby/lobby",
	"results/results",
	"hud/role_screen",
]
const FOLDER: String = "res://ui/%s.tscn"
## The design (TECH_SPEC §9.4). At 1280 × 720 it is the same, only scaled; wider, there is more
## room at the sides.
const DESIGN: Vector2 = Vector2(1920.0, 1080.0)
const PLAYERS: int = 5

var _locale: String
var _roster: Variant


## The engine needs a moment to let go of a sound, and these can be the last tests.
func after() -> void:
	AudioManager.stop_sounds()
	await get_tree().create_timer(0.1).timeout


## With the lobby full, and the longest names.
func before_test() -> void:
	_locale = TranslationServer.get_locale()
	var link: SessionLink = NetSession.get("_link")
	_roster = link.get("_roster")
	var roster: SessionRoster = SessionRoster.new()
	for index: int in PLAYERS:
		roster.add(SessionLink.HOST_ID + index, "W".repeat(32))
	link.set("_roster", roster)


func after_test() -> void:
	TranslationServer.set_locale(_locale)
	var link: SessionLink = NetSession.get("_link")
	link.set("_roster", _roster)


func test_nothing_is_cut_in_any_language() -> void:
	for locale: String in GameConfig.LANGUAGES:
		TranslationServer.set_locale(locale)
		for id: String in SCREENS:
			var screen: Control = _open(id)
			var content: Control = (screen.get_node("Center") as Control).get_child(0)
			# The lines are known when the width is.
			await get_tree().process_frame
			await get_tree().process_frame
			var needed: Vector2 = content.size
			(
				assert_bool(needed.x <= DESIGN.x and needed.y <= DESIGN.y)
				. override_failure_message("%s needs %s in %s" % [id, needed, locale])
				. is_true()
			)


func _open(id: String) -> Control:
	var screen: Control = auto_free((load(FOLDER % id) as PackedScene).instantiate())
	add_child(screen)
	if screen is RoleScreen:
		(screen as RoleScreen).show_character(GameConfig.INGREDIENT)
	elif screen is MatchMenu:
		(screen as MatchMenu).open()
	elif screen is ResultsScreen:
		# One of each: with more rows than players, it is higher than ever.
		var outcomes: Dictionary[int, StringName] = {}
		for outcome: StringName in MatchOutcome.ALL:
			outcomes[SessionLink.HOST_ID + outcomes.size()] = outcome
		(screen as ResultsScreen)._show_outcomes(outcomes)
	return screen
