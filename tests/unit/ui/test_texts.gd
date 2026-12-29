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
## Where a key can be written.
const EVERYWHERE: Array[String] = [
	"res://abilities",
	"res://autoloads",
	"res://core",
	"res://data",
	"res://entities",
	"res://gameplay",
	"res://levels",
	"res://network",
	"res://ui",
	"res://voice",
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


## The ones that are written whole, and the ones that the code puts together.
func test_every_text_is_used() -> void:
	var written: Dictionary[String, bool] = {}
	var pattern: RegEx = RegEx.create_from_string("[A-Z]+(?:_[A-Z0-9]+)+")
	# Who only names it in a comment does not use it.
	var comment: RegEx = RegEx.create_from_string(
		'(?m)^((?:[^"#\\n]|"(?:\\\\.|[^"\\\\\\n])*")*)#.*$'
	)
	for path: String in _files(EVERYWHERE):
		var code: String = comment.sub(FileAccess.get_file_as_string(path), "$1", true)
		for found: RegExMatch in pattern.search_all(code):
			written[found.get_string()] = true
	var built: Array[String] = _built_keys()
	for key: String in _keys().slice(1):
		if not key.is_empty():
			var is_used: bool = written.has(key) or built.has(key)
			assert_bool(is_used).override_failure_message("nobody uses %s" % key).is_true()
	assert_array(_keys()).contains(built)


## The same values, in the same order: the code gives them to both.
func test_both_languages_have_the_same_values() -> void:
	var pattern: RegEx = RegEx.create_from_string("%[a-z%]")
	var table: FileAccess = FileAccess.open(TABLE, FileAccess.READ)
	while not table.eof_reached():
		var row: PackedStringArray = table.get_csv_line()
		if row.size() < 3:
			continue
		var values: Array[PackedStringArray] = [[], []]
		for language: int in values.size():
			for found: RegExMatch in pattern.search_all(row[language + 1]):
				values[language].append(found.get_string())
		assert_array(values[0]).override_failure_message(row[0]).is_equal(values[1])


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


func _built_keys() -> Array[String]:
	var keys: Array[String] = []
	for reason: StringName in REASONS:
		keys.append(MainMenu.key_of(reason))
	for character: StringName in GameConfig.CHARACTERS:
		keys.append(PlayerLabel.CHARACTER_KEY % String(character).to_upper())
	for outcome: StringName in MatchOutcome.ALL:
		keys.append(ResultsScreen.OUTCOME_KEY % String(outcome).to_upper())
	for ability: StringName in GameConfig.ABILITIES.values() + [RoleCard.SMELL]:
		var ability_key: String = "ABILITY_%s" % String(ability).to_upper()
		keys.append_array([ability_key, "%s_TEXT" % ability_key])
	for action: StringName in KeyBindings.ROLES:
		keys.append(KeyRow.NAME_KEY % String(action).to_upper())
	for item: StringName in GameConfig.items:
		keys.append(ItemData.name_key_of(item))
	for button: int in KeyBindings.BUTTONS + KeyBindings.WHEEL:
		keys.append(KeyBindings.BUTTON_KEY % button)
	for key: Key in KeyNames.NAMED:
		keys.append(KeyNames.row_of(key))
	keys.append(KeyNames.NEXT_TO)
	return keys + _keys_of_settings()


func _keys_of_settings() -> Array[String]:
	var keys: Array[String] = []
	for id: StringName in UserSettings.names():
		if id != &"keys":
			keys.append(SettingRow.NAME_KEY % String(id).to_upper())
		for value: Variant in UserSettings.CHOICES.get(id, []):
			var text: String = SettingRow.describe_choice(id, value)
			if text.begins_with("UI_"):
				keys.append(text)
	return keys


func _files(folders: Array[String] = FOLDERS) -> PackedStringArray:
	var files: PackedStringArray = []
	var pending: Array[String] = folders.duplicate()
	while not pending.is_empty():
		var folder: String = pending.pop_back()
		for file: String in DirAccess.get_files_at(folder):
			if file.get_extension() in ["gd", "tscn", "tres"]:
				files.append(folder.path_join(file))
		for child: String in DirAccess.get_directories_at(folder):
			pending.append(folder.path_join(child))
	return files
