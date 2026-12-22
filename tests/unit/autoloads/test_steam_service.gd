class_name TestSteamService
extends GdUnitTestSuite

const Service: GDScript = preload("res://autoloads/steam_service.gd")


func test_it_starts_in_a_normal_game() -> void:
	assert_bool(_can_start("windows", [])).is_true()


func test_it_does_not_start_without_a_window() -> void:
	assert_bool(_can_start("headless", [])).is_false()


func test_it_does_not_start_when_the_argument_asks_for_it() -> void:
	assert_bool(_can_start("windows", ["res://a.tscn", "--no-steam"])).is_false()


func test_a_correct_answer_has_no_problem() -> void:
	var response: Dictionary = {"status": Steam.STEAM_API_INIT_RESULT_OK, "verbal": "Steam is up"}
	assert_str(_find_problem(response)).is_empty()


func test_a_failure_gives_the_reason_of_steam() -> void:
	var response: Dictionary = {
		"status": Steam.STEAM_API_INIT_RESULT_NO_STEAM_CLIENT, "verbal": "No client"
	}
	assert_str(_find_problem(response)).is_equal("No client")


func test_an_answer_without_data_is_a_failure() -> void:
	assert_str(_find_problem({})).is_not_empty()


func test_the_service_of_the_tests_is_disabled() -> void:
	var service: Node = get_tree().root.get_node("SteamService")
	assert_bool(service.get("is_available")).is_false()


# gdlint: disable=unused-argument
## The real call, only where there is no Steam (CI): with Steam open it would show the author
## as playing during the tests.
@warning_ignore("unused_parameter")
func test_without_steam_it_stays_disabled(
	do_skip: bool = Steam.isSteamRunning(), skip_reason: String = "Steam is open"
) -> void:
	var service: Node = auto_free(Service.new())
	service.call("start")
	assert_bool(service.get("is_available")).is_false()
	assert_str(service.get("player_name")).is_empty()


# gdlint: enable=unused-argument


func _can_start(display: String, arguments: PackedStringArray) -> bool:
	return Service.call("can_start", display, arguments)


func _find_problem(response: Dictionary) -> String:
	return Service.call("find_problem", response)


func test_the_lobby_is_not_public() -> void:
	assert_int(Service.LOBBY_TYPE).is_equal(Steam.LOBBY_TYPE_FRIENDS_ONLY)
