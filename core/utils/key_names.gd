class_name KeyNames
extends RefCounted
## The keys that an action can have, and how the player reads each one: what is printed on it in
## its keyboard, or its name in its language.

## The ones that write something are in the place of the keyboard of the United States.
const LETTERS: Vector2i = Vector2i(KEY_A, KEY_Z)
const DIGITS: Vector2i = Vector2i(KEY_0, KEY_9)
## The same name in both languages.
const FUNCTIONS: Vector2i = Vector2i(KEY_F1, KEY_F24)
const SYMBOLS: Array[Key] = [
	KEY_QUOTELEFT,
	KEY_MINUS,
	KEY_EQUAL,
	KEY_BRACKETLEFT,
	KEY_BRACKETRIGHT,
	KEY_BACKSLASH,
	KEY_SEMICOLON,
	KEY_APOSTROPHE,
	KEY_COMMA,
	KEY_PERIOD,
	KEY_SLASH,
	KEY_SECTION,
]
## Each one has its name in the table of texts.
const NAMED: Array[Key] = [
	KEY_SPACE,
	KEY_TAB,
	KEY_BACKSPACE,
	KEY_ENTER,
	KEY_INSERT,
	KEY_DELETE,
	KEY_PAUSE,
	KEY_HOME,
	KEY_END,
	KEY_LEFT,
	KEY_UP,
	KEY_RIGHT,
	KEY_DOWN,
	KEY_PAGEUP,
	KEY_PAGEDOWN,
	KEY_SHIFT,
	KEY_CTRL,
	KEY_ALT,
	KEY_CAPSLOCK,
	KEY_NUMLOCK,
	KEY_SCROLLLOCK,
	KEY_MENU,
	KEY_KP_ENTER,
	KEY_KP_MULTIPLY,
	KEY_KP_DIVIDE,
	KEY_KP_SUBTRACT,
	KEY_KP_PERIOD,
	KEY_KP_ADD,
	KEY_KP_0,
	KEY_KP_1,
	KEY_KP_2,
	KEY_KP_3,
	KEY_KP_4,
	KEY_KP_5,
	KEY_KP_6,
	KEY_KP_7,
	KEY_KP_8,
	KEY_KP_9,
]
const NAME_KEY: String = "UI_KEY_%s"
const NEXT_TO: String = "UI_KEY_NEXT_TO"
## The key beside each one that can write only an accent: the engine does not say which accent.
const NEIGHBOURS: Dictionary[Key, Key] = {
	KEY_QUOTELEFT: KEY_1,
	KEY_MINUS: KEY_0,
	KEY_EQUAL: KEY_BACKSPACE,
	KEY_BRACKETLEFT: KEY_P,
	KEY_BRACKETRIGHT: KEY_ENTER,
	KEY_BACKSLASH: KEY_APOSTROPHE,
	KEY_SEMICOLON: KEY_L,
	KEY_APOSTROPHE: KEY_SEMICOLON,
}


## What the engine says of the keys of a keyboard. Without data, the one of the United States.
class Keyboard:
	extends RefCounted
	## What is printed on a key. For the ones of the accents it gives back the same key.
	var labels: Dictionary[Key, Key] = {}
	var codes: Dictionary[Key, Key] = {}
	## The English ones do not have keys of accents.
	var is_english: bool = true

	func label_of(key: Key) -> Key:
		return labels.get(key, key)

	func is_accent(key: Key) -> bool:
		if is_english or label_of(key) != key or not NEIGHBOURS.has(key):
			return false
		if codes.get(key, key) != key:
			return true
		return SYMBOLS.any(func(it: Key) -> bool: return it != key and label_of(it) == key)


static func has(key: Key) -> bool:
	return _is_printed(key) or key in NAMED or _is_in(FUNCTIONS, key)


static func of(key: Key, keyboard: Keyboard = null) -> String:
	if not _is_printed(key):
		var english: String = OS.get_keycode_string(key)
		if not key in NAMED:
			return english
		return TranslationServer.translate(row_of(key))
	var used: Keyboard = _read_keyboard(key) if keyboard == null else keyboard
	if used.is_accent(key):
		return TranslationServer.translate(NEXT_TO) % of(NEIGHBOURS[key], keyboard)
	return String.chr(used.label_of(key))


## Its row in the table of texts.
static func row_of(key: Key) -> String:
	return NAME_KEY % OS.get_keycode_string(key).to_upper().replace(" ", "_")


static func _is_printed(key: Key) -> bool:
	return _is_in(LETTERS, key) or _is_in(DIGITS, key) or key in SYMBOLS


static func _is_in(limits: Vector2i, key: Key) -> bool:
	return key >= limits.x and key <= limits.y


## Only what is needed to name that key.
static func _read_keyboard(key: Key) -> Keyboard:
	var keyboard: Keyboard = Keyboard.new()
	if DisplayServer.get_name() == "headless":
		return keyboard
	var layout: int = DisplayServer.keyboard_get_current_layout()
	keyboard.is_english = DisplayServer.keyboard_get_layout_language(layout).begins_with("en")
	for other: Key in SYMBOLS + ([key] as Array[Key]):
		keyboard.labels[other] = DisplayServer.keyboard_get_label_from_physical(other)
		keyboard.codes[other] = DisplayServer.keyboard_get_keycode_from_physical(other)
	return keyboard
