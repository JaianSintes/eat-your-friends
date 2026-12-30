class_name TestCredits
extends GdUnitTestSuite
## Everybody in CREDITS.md is on the screen, and the licences can be read.

const SCREEN: PackedScene = preload("res://ui/credits/credits_screen.tscn")


class Behind:
	extends Node
	var heard: int = 0

	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed("menu"):
			heard += 1


## The engine needs a moment to let go of a sound, and these can be the last tests.
func after() -> void:
	AudioManager.stop_sounds()
	await get_tree().create_timer(0.1).timeout


## Without the parser of the game, so that a row that it does not understand is noticed.
func test_nobody_is_missing() -> void:
	var shown: String = _texts(_create_screen())
	var rows: int = 0
	for line: String in FileAccess.get_file_as_string(Credits.PATH).split("\n"):
		var is_row: bool = line.begins_with("| ") and not line.contains("| Licence |")
		if not is_row:
			continue
		rows += 1
		for cell: String in line.split("|").slice(-5, -1):
			assert_str(shown).contains(cell.strip_edges())
	assert_int(rows).is_equal(Credits.read().size())
	assert_int(rows).is_greater(10)


## The licence itself asks for its link and for saying what has been changed.
func test_who_shares_with_cc_by_has_the_whole_attribution() -> void:
	var count: int = 0
	for entry: Credits.Entry in Credits.read():
		if entry.licence.begins_with("CC-BY"):
			count += 1
			assert_str(entry.licence).contains("https://creativecommons.org/licenses/by/")
			assert_str(entry.licence).contains("hanged")
	assert_int(count).is_greater(0)


func _create_screen() -> CreditsScreen:
	var screen: CreditsScreen = auto_free(SCREEN.instantiate())
	add_child(screen)
	screen.open()
	return screen


func _texts(screen: CreditsScreen) -> String:
	var texts: PackedStringArray = []
	for label: Label in screen.get_node("%List").get_children():
		texts.append(label.text)
	return "\n".join(texts)
