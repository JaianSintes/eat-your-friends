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
	&"use_item": PLAYERS,
	&"throw_item": PLAYERS,
	&"drop_item": PLAYERS,
	&"slot_1": PLAYERS,
	&"slot_2": PLAYERS,
	&"slot_3": PLAYERS,
	&"slot_4": Role.CHEF,
	&"slot_5": Role.CHEF,
	&"slot_next": PLAYERS,
	&"slot_prev": PLAYERS,
	&"jump": Role.INGREDIENT,
	&"sprint": Role.INGREDIENT,
	&"interact": Role.INGREDIENT,
	&"ability": Role.INGREDIENT,
	&"flashlight": Role.INGREDIENT,
	&"grab": Role.CHEF,
	&"smell": Role.CHEF,
	&"chef_disguise": Role.CHEF,
	&"spectate_next": Role.SPECTATOR,
	&"spectate_previous": Role.SPECTATOR,
}
const NOTHING: int = 0
## The ones that do something while the key is pressed.
const HELD: Array[StringName] = [
	&"move_forward",
	&"move_back",
	&"move_left",
	&"move_right",
	&"crouch",
	&"sprint",
	&"push_to_talk",
	&"interact",
	&"grab",
	&"throw_item",
	&"ability",
]
## The wheel cannot be held: it is only for the rest.
const WHEEL: Array[MouseButton] = [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]
const BUTTONS: Array[MouseButton] = [
	MOUSE_BUTTON_LEFT,
	MOUSE_BUTTON_RIGHT,
	MOUSE_BUTTON_MIDDLE,
	MOUSE_BUTTON_XBUTTON1,
	MOUSE_BUTTON_XBUTTON2,
]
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
	if code == code_from(_default_events(action)[0], action):
		result.erase(action)
	else:
		result[action] = code
	return result


## Takes out the actions that only an older version had, not to lose the other changes with them.
static func forget_removed(changed: Dictionary) -> void:
	for action: Variant in changed.keys():
		if not ROLES.has(action):
			changed.erase(action)


## Whether those are actions that can be changed, with keys that they can have.
static func are_valid(changed: Dictionary) -> bool:
	if not changed.is_same_typed({} as Dictionary[StringName, int]):
		return false
	for action: StringName in changed:
		var code: int = changed[action]
		if not ROLES.has(action) or not _is_valid(code, action):
			return false
	return true


## The one of an action now.
static func code_of(action: StringName) -> int:
	var events: Array[InputEvent] = InputMap.action_get_events(action)
	return NOTHING if events.is_empty() else code_from(events[0], action)


## NOTHING if it is not something that the action can have.
static func code_from(event: InputEvent, action: StringName) -> int:
	var code: int = NOTHING
	if event is InputEventKey:
		code = (event as InputEventKey).physical_keycode
	elif event is InputEventMouseButton:
		code = -(event as InputEventMouseButton).button_index
	return code if _is_valid(code, action) else NOTHING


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
	return "" if code == NOTHING else KeyNames.of(code as Key)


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


static func _is_valid(code: int, action: StringName) -> bool:
	if code < NOTHING:
		return -code in BUTTONS or (-code in WHEEL and action not in HELD)
	return KeyNames.has(code as Key)
