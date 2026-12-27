class_name MainMenu
extends Control
## First screen: create a lobby or join one with its code.

const REASON_KEY: String = "UI_REASON_%s"
## Seconds that the engine needs to let go of a sound.
const SOUND_END: float = 0.1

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
	_quit.pressed.connect(_on_quit_pressed)
	NetSession.attempt_started.connect(_on_attempt_started)
	NetSession.session_ended.connect(_report)
	_show_version()
	_report(SceneRouter.take_reason())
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
	# The language can be another one now.
	_show_version()
	opener.grab_focus()


func _show_version() -> void:
	_version.text = tr("UI_MENU_VERSION") % NetSession.version
	_version.show()


## A sound that is still on when the engine closes is an error for it.
func _on_quit_pressed() -> void:
	# The one of the button.
	await get_tree().create_timer(SOUND_END).timeout
	AudioManager.stop_sounds()
	await get_tree().create_timer(SOUND_END).timeout
	get_tree().quit()


## Deferred: the attempt is announced before it begins, and it can fail at once.
func _on_attempt_started() -> void:
	_message.text = "UI_MENU_CONNECTING"
	_update_buttons.call_deferred()


## Something has gone wrong, and not because the player has left.
func _report(reason: StringName) -> void:
	var is_error: bool = reason != &"" and reason != SessionLink.LEFT
	_show_reason(reason if is_error else &"")
	if is_error:
		EventBus.error_reported.emit(StringName(key_of(reason)))


func _show_reason(reason: StringName) -> void:
	_message.text = "" if reason.is_empty() else key_of(reason)
	_update_buttons()


func _update_buttons() -> void:
	var is_busy: bool = NetSession.is_busy()
	var is_disabled: bool = is_busy or not NetSession.can_play()
	_create.disabled = is_disabled
	_join.disabled = is_disabled
	_code.editable = not is_disabled
	_cancel.visible = is_busy
