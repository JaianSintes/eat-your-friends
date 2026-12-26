class_name TestCredits
extends GdUnitTestSuite
## Everybody in CREDITS.md is on the screen, and the licences can be read.

const SCREEN: PackedScene = preload("res://ui/credits/credits_screen.tscn")
const MAIN_MENU: PackedScene = preload("res://ui/menus/main_menu.tscn")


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


func test_the_software_goes_apart() -> void:
	var text: String = (
		"| `a.wav` | One | Ana | CC-BY 4.0 | https://a.org |\n\n"
		+ "## Software\n\n| Two | Luis | MIT | https://b.org |"
	)
	var entries: Array[Credits.Entry] = Credits.parse(text)
	assert_int(entries.size()).is_equal(2)
	assert_str(entries[0].title).is_equal("One")
	assert_str(entries[0].licence).is_equal("CC-BY 4.0")
	assert_bool(entries[0].is_software).is_false()
	assert_str(entries[1].title).is_equal("Two")
	assert_str(entries[1].source).is_equal("https://b.org")
	assert_bool(entries[1].is_software).is_true()


func test_the_licences_can_be_read() -> void:
	var screen: CreditsScreen = _create_screen()
	(screen.get_node("%ShowLicences") as Button).button_pressed = true
	var licences: TextEdit = screen.get_node("%Licences")
	assert_bool(licences.visible).is_true()
	for part: String in ["Juan Linietsky", "GodotSteam", "FreeType"]:
		assert_str(licences.text).contains(part)


## What is not a resource is exported only if it is asked for.
func test_the_export_takes_the_files() -> void:
	var preset: ConfigFile = ConfigFile.new()
	assert_int(preset.load("res://export_presets.cfg")).is_equal(OK)
	var filter: String = preset.get_value("preset.0", "include_filter")
	var files: Array[String] = [Credits.PATH]
	files.append_array(Credits.LICENCES.values())
	for file: String in files:
		assert_bool(FileAccess.file_exists(file)).is_true()
		assert_array(filter.replace(" ", "").split(",")).contains([file.trim_prefix("res://")])


func test_it_opens_and_closes_from_the_main_menu() -> void:
	var menu: MainMenu = auto_free(MAIN_MENU.instantiate())
	add_child(menu)
	var screen: CreditsScreen = menu.get_node("%CreditsScreen")
	(menu.get_node("%Credits") as Button).pressed.emit()
	assert_bool(screen.visible).is_true()
	screen.closed.emit()
	assert_bool(screen.visible).is_false()
	assert_bool((menu.get_node("%Center") as Control).visible).is_true()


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
