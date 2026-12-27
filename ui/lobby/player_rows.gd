class_name PlayerRows
extends GridContainer
## A row for each player of the lobby: its name, what it has chosen and, for the host, the
## button to take it out.

const SPEAKING_COLOR: Color = Color(0.45, 0.9, 0.45)
## So that what goes after a name is always seen.
const MAX_NAME_LENGTH: int = 16

## The cells of each player, in the order of the columns. They stay as long as the player: a
## click that has begun on the button of one of them cannot end on the one of another.
var _rows: Dictionary[int, Array] = {}
var _speaking: Dictionary[int, bool] = {}


func _ready() -> void:
	EventBus.player_speaking_changed.connect(_on_speaking_changed)


func show_players(player_ids: PackedInt32Array, choices: LobbyChoices) -> void:
	for player_id: int in _rows.keys():
		if not player_ids.has(player_id):
			for cell: Control in _rows[player_id]:
				cell.free()
			_rows.erase(player_id)
	# Whoever arrives goes last, as in the list.
	for player_id: int in player_ids:
		if not _rows.has(player_id):
			_add_row(player_id)
		_fill_row(player_id, choices)


## When it is not, nobody can be taken out.
func set_open(is_open: bool) -> void:
	for child: Node in get_children():
		var expel: Button = child as Button
		if expel != null:
			expel.disabled = not is_open


## Without a name, by its place in the lobby.
static func describe(player_id: int) -> String:
	var text: String = NetSession.player_name(player_id)
	if text.length() > MAX_NAME_LENGTH:
		return text.left(MAX_NAME_LENGTH).strip_edges() + "…"
	if text.is_empty():
		var index: int = NetSession.players().find(player_id)
		text = String(TranslationServer.translate("UI_LOBBY_PLAYER")) % (index + 1)
	return text


func _add_row(player_id: int) -> void:
	var name_label: Label = _create_text()
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var cells: Array[Control] = [name_label, _create_text(), _create_text(), _create_text()]
	cells.append(_create_expel(player_id))
	for cell: Control in cells:
		add_child(cell)
	_rows[player_id] = cells
	_color(player_id)


func _fill_row(player_id: int, choices: LobbyChoices) -> void:
	var text: String = describe(player_id)
	if player_id == SessionLink.HOST_ID:
		text = tr("UI_LOBBY_HOST") % text
	if player_id == multiplayer.get_unique_id():
		text = tr("UI_LOBBY_YOU") % text
	var ingredient: StringName = choices.ingredient_of(player_id)
	var has_chosen: bool = ingredient != LobbyChoices.NOTHING
	var key: String = PlayerLabel.CHARACTER_KEY % String(ingredient).to_upper()
	var texts: Array[String] = [
		text,
		tr(key if has_chosen else "UI_LOBBY_NO_INGREDIENT"),
		tr("UI_LOBBY_WANTS_CHEF") if choices.wants_chef(player_id) else "",
		tr("UI_LOBBY_READY") if choices.is_ready(player_id) else "",
	]
	for column: int in texts.size():
		var label: Label = _rows[player_id][column]
		label.text = texts[column]


func _create_text() -> Label:
	var label: Label = Label.new()
	# Already translated, and a name is not a key.
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return label


## The host cannot take itself out. The place stays, so that the rows are the same.
func _create_expel(player_id: int) -> Control:
	if not NetSession.is_host() or player_id == SessionLink.HOST_ID:
		return Control.new()
	var button: Button = Button.new()
	button.text = "UI_LOBBY_EXPEL"
	button.theme_type_variation = &"QuietButton"
	button.pressed.connect(NetSession.choices.expel.bind(player_id))
	return button


func _on_speaking_changed(player_id: int, is_speaking: bool) -> void:
	_speaking[player_id] = is_speaking
	_color(player_id)


func _color(player_id: int) -> void:
	if _rows.has(player_id):
		var is_speaking: bool = _speaking.get(player_id, false)
		var label: Label = _rows[player_id][0]
		label.modulate = SPEAKING_COLOR if is_speaking else Color.WHITE
