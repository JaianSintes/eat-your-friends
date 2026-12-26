class_name KeyBindings
extends RefCounted
## The key or the button of the mouse of each action (TECH_SPEC §9.2), and their names. The
## default ones are in the project settings; UserSettings keeps only the ones that were changed.
##
## A code is a physical key, the same one in any keyboard, or a button of the mouse in negative.

enum Role { INGREDIENT = 1, CHEF = 2, SPECTATOR = 4 }

const PLAYERS: int = Role.INGREDIENT | Role.CHEF
const EVERYBODY: int = PLAYERS | Role.SPECTATOR
## Who uses each action. All of them can be changed: `menu` is not here.
const ROLES: Dictionary[StringName, int] = {
	&"move_forward": PLAYERS,
	&"move_back": PLAYERS,
	&"move_left": PLAYERS,
	&"move_right": PLAYERS,
	&"crouch": PLAYERS,
	&"push_to_talk": EVERYBODY,
	&"toggle_mute": EVERYBODY,
	&"close_card": PLAYERS,
	&"jump": Role.INGREDIENT,
	&"sprint": Role.INGREDIENT,
	&"interact": Role.INGREDIENT,
	&"ability": Role.INGREDIENT,
	&"flashlight": Role.INGREDIENT,
	&"disguise_1": Role.INGREDIENT,
	&"disguise_2": Role.INGREDIENT,
	&"disguise_3": Role.INGREDIENT,
	&"disguise_4": Role.INGREDIENT,
	&"grab": Role.CHEF,
	&"smell": Role.CHEF,
	&"spectate_next": Role.SPECTATOR,
	&"spectate_previous": Role.SPECTATOR,
}
const NOTHING: int = 0
## The wheel cannot be held, so it is not here.
const BUTTONS: Array[MouseButton] = [
	MOUSE_BUTTON_LEFT,
	MOUSE_BUTTON_RIGHT,
	MOUSE_BUTTON_MIDDLE,
	MOUSE_BUTTON_XBUTTON1,
	MOUSE_BUTTON_XBUTTON2,
]
## The first one is of the menu, and the others are of the system.
const FORBIDDEN: Array[Key] = [KEY_NONE, KEY_ESCAPE, KEY_META, KEY_PRINT]
## Of the names that are not the same in every language.
const NAME_KEY: String = "UI_KEY_%s"
const BUTTON_KEY: String = "UI_KEY_MOUSE_%d"


## Gives every action its key: the changed one or, if there is none, the default one.
static func apply(changed: Dictionary[StringName, int]) -> void:
	for action: StringName in ROLES:
		InputMap.action_erase_events(action)
		if changed.has(action):
			InputMap.action_add_event(action, _event_of(changed[action]))
			continue
		for event: InputEvent in _default_events(action):
			InputMap.action_add_event(action, event)


## The changed ones after giving a key to an action.
static func with(
	changed: Dictionary[StringName, int], action: StringName, code: int
) -> Dictionary[StringName, int]:
	var result: Dictionary[StringName, int] = changed.duplicate()
	if code == code_from(_default_events(action)[0]):
		result.erase(action)
	else:
		result[action] = code
	return result


## Whether those are actions that can be changed, with keys that they can have.
static func are_valid(changed: Dictionary) -> bool:
	if not changed.is_same_typed({} as Dictionary[StringName, int]):
		return false
	for action: StringName in changed:
		var code: int = changed[action]
		if not ROLES.has(action) or not _is_valid(code):
			return false
	return true


## The one of an action now.
static func code_of(action: StringName) -> int:
	var events: Array[InputEvent] = InputMap.action_get_events(action)
	return NOTHING if events.is_empty() else code_from(events[0])


## NOTHING if it is not something that an action can have.
static func code_from(event: InputEvent) -> int:
	var code: int = NOTHING
	if event is InputEventKey:
		code = (event as InputEventKey).physical_keycode
	elif event is InputEventMouseButton:
		code = -(event as InputEventMouseButton).button_index
	return code if _is_valid(code) else NOTHING


## The other actions of the same role with the same key. The ones of different roles never meet:
## nobody has two at once.
static func find_conflicts(action: StringName) -> Array[StringName]:
	var found: Array[StringName] = []
	for other: StringName in ROLES:
		var is_together: bool = ROLES[action] & ROLES[other] != 0
		if other != action and is_together and code_of(other) == code_of(action):
			found.append(other)
	return found


## The key of an action now, as the player reads it.
static func name_of(action: StringName) -> String:
	var code: int = code_of(action)
	if code < NOTHING:
		return TranslationServer.translate(BUTTON_KEY % -code)
	var key: Key = code as Key
	# In another keyboard the same key can have another letter.
	if DisplayServer.get_name() != "headless":
		key = DisplayServer.keyboard_get_label_from_physical(key)
	var english: String = OS.get_keycode_string(key)
	var text: String = NAME_KEY % english.to_upper().replace(" ", "_")
	var translated: String = TranslationServer.translate(text)
	return english if translated == text else translated


static func _default_events(action: StringName) -> Array[InputEvent]:
	var setting: Dictionary = ProjectSettings.get_setting("input/%s" % action)
	var saved: Array = setting["events"]
	var events: Array[InputEvent] = []
	events.assign(saved)
	return events


static func _event_of(code: int) -> InputEvent:
	if code < NOTHING:
		var button: InputEventMouseButton = InputEventMouseButton.new()
		button.button_index = -code as MouseButton
		return button
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = code as Key
	return key


static func _is_valid(code: int) -> bool:
	if code < NOTHING:
		return -code in BUTTONS
	return not code in FORBIDDEN and not OS.get_keycode_string(code as Key).is_empty()
