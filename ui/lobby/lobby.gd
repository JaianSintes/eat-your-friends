class_name LobbyScreen
extends Control
## Who is in the lobby, what each one wants to be, how to invite others and the button to start.

## The match has started, and this machine is loading it: nothing can be changed.
var _is_loading: bool = false

@onready var _players_title: Label = %PlayersTitle
@onready var _players: PlayerRows = %Players
@onready var _ingredients: IngredientPicker = %Ingredients
@onready var _want_chef: CheckBox = %WantChef
@onready var _code: Label = %Code
@onready var _copy: Button = %Copy
@onready var _invite: Button = %Invite
@onready var _push_to_talk: Button = %PushToTalk
@onready var _ready_button: CheckBox = %Ready
@onready var _size: Button = %Size
@onready var _start: Button = %Start
@onready var _hint: Label = %Hint
@onready var _message: Label = %Message
@onready var _leave: Button = %Leave
@onready var _voice: VoiceChat = $VoiceChat
@onready var _microphone: MicrophoneIcon = %MicrophoneIcon


func _ready() -> void:
	_copy.pressed.connect(_on_copy_pressed)
	_invite.pressed.connect(_on_invite_pressed)
	_start.pressed.connect(NetSession.start_match)
	_leave.pressed.connect(NetSession.leave)
	_push_to_talk.button_pressed = GameConfig.settings.is_push_to_talk
	_push_to_talk.toggled.connect(_on_push_to_talk_toggled)
	_show_microphone()
	_microphone.watch(_voice)
	_ingredients.chosen.connect(NetSession.choices.choose_ingredient)
	_want_chef.toggled.connect(NetSession.choices.want_chef)
	_ready_button.toggled.connect(NetSession.choices.set_ready)
	NetSession.choices.changed.connect(_update)
	NetSession.match_started.connect(_on_match_started)
	EventBus.player_joined.connect(_update.unbind(1))
	EventBus.player_left.connect(_update.unbind(1))
	_code.text = tr("UI_LOBBY_CODE") % NetSession.lobby_code()
	_invite.visible = NetSession.can_invite()
	_start.visible = NetSession.is_host()
	_ready_button.visible = not NetSession.is_host()
	_size.visible = NetSession.is_host() and OS.is_debug_build()
	_size.pressed.connect(_on_size_pressed)
	_show_size()
	_update()
	LobbyRoute.add_if_requested(self)


func _update() -> void:
	# The session can end before the screen changes.
	if not NetSession.is_active():
		return
	var player_ids: PackedInt32Array = NetSession.players()
	var choices: LobbyChoices = NetSession.choices.current
	var own_id: int = multiplayer.get_unique_id()
	_players.show_players(player_ids, choices)
	_players.set_open(not _is_loading)
	_ingredients.is_open = not _is_loading
	_ingredients.show_choices(choices, PlayerRows.describe)
	_want_chef.set_pressed_no_signal(choices.wants_chef(own_id))
	_ready_button.set_pressed_no_signal(choices.is_ready(own_id))
	var counts: Array[int] = [player_ids.size(), SessionRoster.MAX_PLAYERS]
	_players_title.text = tr("UI_LOBBY_PLAYERS") % counts
	_start.disabled = _is_loading or not NetSession.can_start_match()
	for control: BaseButton in (
		[_want_chef, _ready_button, _size, _invite, _copy] as Array[BaseButton]
	):
		control.disabled = _is_loading
	_hint.text = _find_hint(player_ids, choices)


func _find_hint(player_ids: PackedInt32Array, choices: LobbyChoices) -> String:
	if _is_loading:
		return tr("UI_LOBBY_LOADING")
	if not NetSession.is_host():
		var is_ready: bool = choices.is_ready(multiplayer.get_unique_id())
		return tr("UI_LOBBY_WAITING" if is_ready else "UI_LOBBY_PRESS_READY")
	if not _start.disabled:
		return ""
	if player_ids.size() < JoinRules.MIN_PLAYERS:
		return tr("UI_LOBBY_MISSING") % JoinRules.MIN_PLAYERS
	var missing: PackedStringArray = []
	for player_id: int in player_ids:
		if not choices.is_ready(player_id):
			missing.append(PlayerRows.describe(player_id))
	return tr("UI_LOBBY_NOT_READY") % ", ".join(missing)


func _on_match_started() -> void:
	_is_loading = true
	_message.text = ""
	_update()


func _on_push_to_talk_toggled(is_on: bool) -> void:
	GameConfig.change_setting(&"is_push_to_talk", is_on)
	_show_microphone()


func _show_microphone() -> void:
	var is_open: bool = not GameConfig.settings.is_push_to_talk
	var key: String = KeyBindings.name_of(VoiceChat.PUSH_TO_TALK)
	_push_to_talk.text = (
		"UI_LOBBY_OPEN_MICROPHONE" if is_open else tr("UI_LOBBY_PUSH_TO_TALK") % key
	)


## Development, until the author chooses one (GDD §4.1).
func _on_size_pressed() -> void:
	var index: int = GameConfig.SIZES.find(GameConfig.wanted_ingredient_size())
	GameConfig.debug_ingredient_size = GameConfig.SIZES[(index + 1) % GameConfig.SIZES.size()]
	_show_size()


func _show_size() -> void:
	_size.text = tr("UI_LOBBY_SIZE") % GameConfig.wanted_ingredient_size()


func _on_copy_pressed() -> void:
	DisplayServer.clipboard_set(NetSession.lobby_code())
	_message.text = "UI_LOBBY_COPIED"


func _on_invite_pressed() -> void:
	_message.text = "" if NetSession.invite() else "UI_LOBBY_NO_OVERLAY"
