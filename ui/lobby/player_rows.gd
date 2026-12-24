class_name PlayerRows
extends GridContainer
## A row for each player of the lobby: its name, what it has chosen and, for the host, the
## button to take it out.

const SPEAKING_COLOR: Color = Color(0.45, 0.9, 0.45)
## So that what goes after a name is always seen.
const MAX_NAME_LENGTH: int = 20

var _names: Dictionary[int, Label] = {}
var _speaking: Dictionary[int, bool] = {}


func _ready() -> void:
	EventBus.player_speaking_changed.connect(_on_speaking_changed)


func show_players(player_ids: PackedInt32Array, choices: LobbyChoices) -> void:
	for cell: Node in get_children():
		remove_child(cell)
		cell.queue_free()
	_names.clear()
	for player_id: int in player_ids:
		_add_row(player_id, choices)


## Without a name, by its place in the lobby.
static func describe(player_id: int) -> String:
	var text: String = NetSession.player_name(player_id)
	if text.length() > MAX_NAME_LENGTH:
		return text.left(MAX_NAME_LENGTH).strip_edges() + "…"
	if text.is_empty():
		var index: int = NetSession.players().find(player_id)
		text = String(TranslationServer.translate("UI_LOBBY_PLAYER")) % (index + 1)
	return text


func _add_row(player_id: int, choices: LobbyChoices) -> void:
	var text: String = describe(player_id)
	if player_id == SessionLink.HOST_ID:
		text = tr("UI_LOBBY_HOST") % text
	if player_id == multiplayer.get_unique_id():
		text = tr("UI_LOBBY_YOU") % text
	var name_label: Label = _add_text(text)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_names[player_id] = name_label
	_color(player_id)
	var ingredient: StringName = choices.ingredient_of(player_id)
	var has_chosen: bool = ingredient != LobbyChoices.NOTHING
	var key: String = PlayerLabel.CHARACTER_KEY % String(ingredient).to_upper()
	_add_text(tr(key if has_chosen else "UI_LOBBY_NO_INGREDIENT"))
	_add_text(tr("UI_LOBBY_WANTS_CHEF") if choices.wants_chef(player_id) else "")
	_add_text(tr("UI_LOBBY_READY") if choices.is_ready(player_id) else "")
	_add_expel(player_id)


func _add_text(text: String) -> Label:
	var label: Label = Label.new()
	# Already translated, and a name is not a key.
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.text = text
	add_child(label)
	return label


## The host cannot take itself out. The place stays, so that the rows are the same.
func _add_expel(player_id: int) -> void:
	if not NetSession.is_host() or player_id == SessionLink.HOST_ID:
		add_child(Control.new())
		return
	var button: Button = Button.new()
	button.text = "UI_LOBBY_EXPEL"
	button.pressed.connect(NetSession.choices.expel.bind(player_id))
	add_child(button)


func _on_speaking_changed(player_id: int, is_speaking: bool) -> void:
	_speaking[player_id] = is_speaking
	_color(player_id)


func _color(player_id: int) -> void:
	if _names.has(player_id):
		var is_speaking: bool = _speaking.get(player_id, false)
		_names[player_id].modulate = SPEAKING_COLOR if is_speaking else Color.WHITE
