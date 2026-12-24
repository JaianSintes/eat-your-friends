class_name LobbyScreen
extends Control
## Who is in the lobby, how to invite others and the button to start.

const SPEAKING_COLOR: Color = Color(0.45, 0.9, 0.45)

var _labels: Dictionary[int, Label] = {}
var _speaking: Dictionary[int, bool] = {}

@onready var _players_title: Label = %PlayersTitle
@onready var _players: VBoxContainer = %Players
@onready var _code: Label = %Code
@onready var _copy: Button = %Copy
@onready var _invite: Button = %Invite
@onready var _push_to_talk: Button = %PushToTalk
@onready var _ready_button: CheckBox = %Ready
@onready var _start: Button = %Start
@onready var _hint: Label = %Hint
@onready var _message: Label = %Message
@onready var _leave: Button = %Leave


func _ready() -> void:
	_copy.pressed.connect(_on_copy_pressed)
	_invite.pressed.connect(_on_invite_pressed)
	_start.pressed.connect(NetSession.start_match)
	_leave.pressed.connect(NetSession.leave)
	_push_to_talk.button_pressed = GameConfig.is_push_to_talk
	_push_to_talk.toggled.connect(_on_push_to_talk_toggled)
	_show_microphone()
	_ready_button.toggled.connect(NetSession.choices.set_ready)
	NetSession.choices.changed.connect(_show_players)
	EventBus.player_speaking_changed.connect(_show_speaking)
	EventBus.player_joined.connect(_show_players.unbind(1))
	EventBus.player_left.connect(_show_players.unbind(1))
	_code.text = tr("UI_LOBBY_CODE") % NetSession.lobby_code()
	_invite.visible = NetSession.can_invite()
	_start.visible = NetSession.is_host()
	_ready_button.visible = not NetSession.is_host()
	_show_players()


func _show_players() -> void:
	# The session can end before the screen changes.
	if not NetSession.is_active():
		return
	for label: Node in _players.get_children():
		label.queue_free()
	_labels.clear()
	var player_ids: PackedInt32Array = NetSession.players()
	for index: int in player_ids.size():
		var label: Label = Label.new()
		# A name is not a key of the translations.
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.text = _describe(player_ids[index], index)
		_players.add_child(label)
		_labels[player_ids[index]] = label
		_color(player_ids[index])
	var counts: Array[int] = [player_ids.size(), SessionRoster.MAX_PLAYERS]
	_players_title.text = tr("UI_LOBBY_PLAYERS") % counts
	_start.disabled = not NetSession.can_start_match()
	var choices: LobbyChoices = NetSession.choices.current
	_ready_button.set_pressed_no_signal(choices.is_ready(multiplayer.get_unique_id()))
	_hint.text = _find_hint(player_ids, choices)


func _show_speaking(player_id: int, is_speaking: bool) -> void:
	_speaking[player_id] = is_speaking
	_color(player_id)


func _color(player_id: int) -> void:
	if _labels.has(player_id):
		var is_speaking: bool = _speaking.get(player_id, false)
		_labels[player_id].modulate = SPEAKING_COLOR if is_speaking else Color.WHITE


func _describe(player_id: int, index: int) -> String:
	var text: String = NetSession.player_name(player_id)
	if text.is_empty():
		text = tr("UI_LOBBY_PLAYER") % (index + 1)
	if player_id == SessionLink.HOST_ID:
		text = tr("UI_LOBBY_HOST") % text
	return tr("UI_LOBBY_YOU") % text if player_id == multiplayer.get_unique_id() else text


func _find_hint(player_ids: PackedInt32Array, choices: LobbyChoices) -> String:
	if not NetSession.is_host():
		var is_ready: bool = choices.is_ready(multiplayer.get_unique_id())
		return "UI_LOBBY_WAITING" if is_ready else "UI_LOBBY_PRESS_READY"
	if not _start.disabled:
		return ""
	if player_ids.size() < JoinRules.MIN_PLAYERS:
		return tr("UI_LOBBY_MISSING") % JoinRules.MIN_PLAYERS
	return "UI_LOBBY_NOT_ALL_READY"


func _on_push_to_talk_toggled(is_on: bool) -> void:
	GameConfig.is_push_to_talk = is_on
	_show_microphone()


func _show_microphone() -> void:
	var is_open: bool = not GameConfig.is_push_to_talk
	_push_to_talk.text = "UI_LOBBY_OPEN_MICROPHONE" if is_open else "UI_LOBBY_PUSH_TO_TALK"


func _on_copy_pressed() -> void:
	DisplayServer.clipboard_set(NetSession.lobby_code())
	_message.text = "UI_LOBBY_COPIED"


func _on_invite_pressed() -> void:
	_message.text = "" if NetSession.invite() else "UI_LOBBY_NO_OVERLAY"
