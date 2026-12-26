class_name TestKeyNames
extends GdUnitTestSuite
## Every key that an action can have is read in the language and the keyboard of the player.

const TABLE: String = "res://data/localization/translations.csv"
## All the codes of keys are below this one.
const LAST: int = KEY_SPECIAL + 1024
## What Windows says of a Spanish keyboard. The accents are the keys beside the P and the Ñ.
const SPANISH_LABELS: Dictionary[Key, int] = {
	KEY_MINUS: 0x27,
	KEY_SLASH: 0x2D,
	KEY_SEMICOLON: 0xD1,
	KEY_EQUAL: 0xA1,
	KEY_BACKSLASH: 0xC7,
	KEY_BRACKETRIGHT: 0x2B,
	KEY_QUOTELEFT: 0xBA,
	KEY_SECTION: 0x3C,
}
const SPANISH_NAMES: Dictionary[Key, String] = {
	KEY_MINUS: "'",
	KEY_APOSTROPHE: "Junto a Ñ",
	KEY_SLASH: "-",
	KEY_KP_SUBTRACT: "Num -",
	KEY_BRACKETLEFT: "Junto a P",
	KEY_BRACKETRIGHT: "+",
	KEY_KP_ADD: "Num +",
	KEY_SEMICOLON: "Ñ",
	KEY_COMMA: ",",
	KEY_PERIOD: ".",
	KEY_SECTION: "<",
	KEY_KP_ENTER: "Num Intro",
	KEY_F5: "F5",
	KEY_G: "G",
}

var _locale: String


func before_test() -> void:
	_locale = TranslationServer.get_locale()


func after_test() -> void:
	TranslationServer.set_locale(_locale)


func test_every_key_that_can_be_chosen_has_its_own_name() -> void:
	var table: String = FileAccess.get_file_as_string(TABLE)
	for locale: String in GameConfig.LANGUAGES:
		TranslationServer.set_locale(locale)
		for keyboard: KeyNames.Keyboard in [KeyNames.Keyboard.new(), _spanish()]:
			var names: Dictionary[String, Key] = {}
			for key: Key in _accepted():
				var text: String = KeyNames.of(key, keyboard)
				var problem: String = "%s: %s is %s" % [locale, OS.get_keycode_string(key), text]
				assert_bool(names.has(text)).override_failure_message(problem).is_false()
				assert_str(text).override_failure_message(problem).is_not_empty()
				assert_str(text).override_failure_message(problem).not_contains("UI_")
				names[text] = key
				if key in KeyNames.NAMED:
					assert_str(table).contains("\n%s," % KeyNames.row_of(key))


## Without a row, a name longer than a letter would be the English one of the engine.
func test_what_is_not_in_the_table_is_what_the_key_has_printed() -> void:
	for key: Key in _accepted():
		if not key in KeyNames.NAMED and not OS.get_keycode_string(key).begins_with("F"):
			assert_int(KeyNames.of(key, KeyNames.Keyboard.new()).length()).is_equal(1)


func test_in_a_spanish_keyboard_each_key_has_what_is_printed_on_it() -> void:
	TranslationServer.set_locale("es")
	for key: Key in SPANISH_NAMES:
		assert_str(KeyNames.of(key, _spanish())).is_equal(SPANISH_NAMES[key])


## There, the same signs that would be an accent in another one are real.
func test_an_english_keyboard_has_no_accents() -> void:
	var british: KeyNames.Keyboard = KeyNames.Keyboard.new()
	british.codes[KEY_APOSTROPHE] = KEY_QUOTELEFT
	assert_str(KeyNames.of(KEY_APOSTROPHE, british)).is_equal("'")


func test_the_keys_of_the_system_cannot_be_chosen() -> void:
	for key: Key in [KEY_NONE, KEY_ESCAPE, KEY_META, KEY_PRINT, KEY_VOLUMEUP, KEY_MEDIAPLAY]:
		assert_bool(KeyNames.has(key)).is_false()


func _accepted() -> Array[Key]:
	var keys: Array[Key] = []
	for codes: Array in [range(256), range(KEY_SPECIAL, LAST)]:
		for code: int in codes:
			if KeyNames.has(code as Key):
				keys.append(code as Key)
	return keys


func _spanish() -> KeyNames.Keyboard:
	var keyboard: KeyNames.Keyboard = KeyNames.Keyboard.new()
	keyboard.is_english = false
	for key: Key in SPANISH_LABELS:
		keyboard.labels[key] = SPANISH_LABELS[key] as Key
	keyboard.codes[KEY_BRACKETLEFT] = KEY_QUOTELEFT
	return keyboard
