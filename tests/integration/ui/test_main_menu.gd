class_name TestMainMenu
extends GdUnitTestSuite

const MENU: PackedScene = preload("res://ui/menus/main_menu.tscn")


## An invitation of Steam starts it without touching the menu.
func test_it_says_that_it_is_connecting_whoever_starts_it() -> void:
	var menu: MainMenu = auto_free(MENU.instantiate())
	add_child(menu)
	NetSession.attempt_started.emit()
	assert_str((menu.get_node("%Message") as Label).text).is_equal("UI_MENU_CONNECTING")
