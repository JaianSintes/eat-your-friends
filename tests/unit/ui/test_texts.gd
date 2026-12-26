class_name TestTexts
extends GdUnitTestSuite
## Every text of the interface comes from the table.

const CONFIG: GDScript = preload("res://autoloads/game_config.gd")
const TABLE: String = "res://data/localization/translations.csv"
const FOLDERS: Array[String] = ["res://ui", "res://gameplay", "res://autoloads", "res://network"]
const REASONS: Array[StringName] = [
	JoinRules.SESSION_FULL,
	JoinRules.VERSION_MISMATCH,
	JoinRules.MATCH_IN_PROGRESS,
	LobbyData.LOBBY_NOT_FOUND,
	SteamLobby.LOBBY_FAILED,
	SessionLink.CONNECTION_FAILED,
	SessionLink.HOST_LEFT,
	SessionLink.HOST_LOST,
	SessionLink.EXPELLED,
	&"no_steam",
	MatchEnd.CHEF_LEFT,
]


func after_test() -> void:
	TranslationServer.set_locale("en")


func test_every_reason_has_its_text() -> void:
	for reason: StringName in REASONS:
		assert_array(_keys()).contains([MainMenu.key_of(reason)])


func test_every_character_and_outcome_has_its_text() -> void:
	for character: StringName in GameConfig.CHARACTERS:
		var key: String = PlayerLabel.CHARACTER_KEY % String(character).to_upper()
		assert_array(_keys()).contains([key])
	for outcome: StringName in MatchOutcome.ALL:
		var key: String = ResultsScreen.OUTCOME_KEY % String(outcome).to_upper()
		assert_array(_keys()).contains([key])


func test_every_key_in_use_is_in_the_table() -> void:
	var pattern: RegEx = RegEx.create_from_string('"(UI_[A-Z0-9_]+[A-Z0-9])"')
	var used: int = 0
	for path: String in _files():
		for found: RegExMatch in pattern.search_all(FileAccess.get_file_as_string(path)):
			used += 1
			assert_array(_keys()).contains([found.get_string(1)])
	assert_int(used).is_greater(0)


func test_the_texts_of_the_scenes_are_keys() -> void:
	var pattern: RegEx = RegEx.create_from_string('(?m)^(?:placeholder_)?text = "(.*)"$')
	for path: String in _files():
		for found: RegExMatch in pattern.search_all(FileAccess.get_file_as_string(path)):
			assert_array(_keys()).contains([found.get_string(1)])


## A comma without quotes would cut a text and move the other language.
func test_each_text_has_its_three_columns() -> void:
	var table: FileAccess = FileAccess.open(TABLE, FileAccess.READ)
	while not table.eof_reached():
		var row: PackedStringArray = table.get_csv_line()
		if row != PackedStringArray([""]):
			assert_int(row.size()).override_failure_message(row[0]).is_equal(3)


func test_every_ability_has_its_texts() -> void:
	var needed: Array[String] = []
	for ability: StringName in GameConfig.ABILITIES.values() + [RoleCard.SMELL]:
		var key: String = "ABILITY_%s" % String(ability).to_upper()
		needed.append_array([key, "%s_TEXT" % key])
	assert_array(_keys()).contains(needed)


func test_the_game_speaks_both_languages() -> void:
	TranslationServer.set_locale("en")
	assert_str(tr("UI_MENU_JOIN")).is_equal("Join")
	TranslationServer.set_locale("es")
	assert_str(tr("UI_MENU_JOIN")).is_equal("Unirse")


func test_spanish_in_steam_changes_the_language() -> void:
	TranslationServer.set_locale("en")
	# Its own one: the real one would remember the Spanish of Steam in the next tests.
	var config: Node = auto_free(CONFIG.new())
	add_child(config)
	config.call("use_language_of_steam", "german")
	assert_str(TranslationServer.get_locale()).is_equal("en")
	config.call("use_language_of_steam", "latam")
	assert_str(TranslationServer.get_locale()).is_equal("es")


func _keys() -> PackedStringArray:
	var keys: PackedStringArray = []
	for line: String in FileAccess.get_file_as_string(TABLE).split("\n"):
		keys.append(line.get_slice(",", 0))
	return keys


func _files() -> PackedStringArray:
	var files: PackedStringArray = []
	var pending: Array[String] = FOLDERS.duplicate()
	while not pending.is_empty():
		var folder: String = pending.pop_back()
		for file: String in DirAccess.get_files_at(folder):
			if file.get_extension() in ["gd", "tscn"]:
				files.append(folder.path_join(file))
		for child: String in DirAccess.get_directories_at(folder):
			pending.append(folder.path_join(child))
	return files
