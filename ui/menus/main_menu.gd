class_name MainMenu
extends Control
## First screen: create a lobby or join one with its code.

const REASON_KEY: String = "UI_REASON_%s"

@onready var _create: Button = %Create
@onready var _code: LineEdit = %Code
@onready var _join: Button = %Join
@onready var _cancel: Button = %Cancel
@onready var _how_to_play: Button = %HowToPlay
@onready var _settings: Button = %Settings
@onready var _credits: Button = %Credits
@onready var _quit: Button = %Quit
@onready var _message: Label = %Message
@onready var _version: Label = %Version
@onready var _options: Control = %Center
@onready var _cards: HowToPlay = %Cards
@onready var _settings_screen: SettingsScreen = %SettingsScreen
@onready var _credits_screen: CreditsScreen = %CreditsScreen


func _ready() -> void:
	_create.pressed.connect(NetSession.create_lobby)
	_join.pressed.connect(_on_join_pressed)
	_code.text_submitted.connect(_on_join_pressed.unbind(1))
	_cancel.pressed.connect(NetSession.leave)
	_how_to_play.pressed.connect(_open.bind(_cards.open))
	_cards.closed.connect(_close.bind(_cards, _how_to_play))
	_settings.pressed.connect(_open.bind(_settings_screen.open))
	_settings_screen.closed.connect(_close.bind(_settings_screen, _settings))
	_credits.pressed.connect(_open.bind(_credits_screen.open))
	_credits_screen.closed.connect(_close.bind(_credits_screen, _credits))
	_quit.pressed.connect(get_tree().quit)
	NetSession.attempt_started.connect(_on_attempt_started)
	NetSession.session_ended.connect(_show_reason)
	_version.text = tr("UI_MENU_VERSION") % NetSession.version
	_show_reason(SceneRouter.take_reason())
	if _message.text.is_empty() and not NetSession.can_play():
		_show_reason(NetSession.NO_STEAM)
	_create.grab_focus()


## The key of a reason to end a session.
static func key_of(reason: StringName) -> String:
	return REASON_KEY % String(reason).to_upper()


func _on_join_pressed() -> void:
	NetSession.join_lobby(_code.text)


func _open(open_screen: Callable) -> void:
	_options.hide()
	_version.hide()
	open_screen.call()


func _close(screen: Control, opener: Button) -> void:
	screen.hide()
	_options.show()
	_version.show()
	opener.grab_focus()


## Deferred: the attempt is announced before it begins, and it can fail at once.
func _on_attempt_started() -> void:
	_message.text = "UI_MENU_CONNECTING"
	_update_buttons.call_deferred()


func _show_reason(reason: StringName) -> void:
	var has_message: bool = reason != &"" and reason != SessionLink.LEFT
	_message.text = key_of(reason) if has_message else ""
	_update_buttons()


func _update_buttons() -> void:
	var is_busy: bool = NetSession.is_busy()
	var is_disabled: bool = is_busy or not NetSession.can_play()
	_create.disabled = is_disabled
	_join.disabled = is_disabled
	_code.editable = not is_disabled
	_cancel.visible = is_busy
