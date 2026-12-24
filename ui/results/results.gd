class_name ResultsScreen
extends Control
## How the match has ended: a row for each player and the way back to the lobby (GDD §8.4).

const WINNER_COLOR: Color = Color(0.45, 0.9, 0.45)
const OUTCOME_KEY: String = "UI_OUTCOME_%s"
const CHARACTER_KEY: String = "CHARACTER_%s"

var _remaining: float = 0.0

@onready var _title: Label = %Title
@onready var _reason: Label = %Reason
@onready var _rows: GridContainer = %Rows
@onready var _countdown: Label = %Countdown
@onready var _back: Button = %Back


func _ready() -> void:
	hide()
	set_process(false)
	_back.visible = NetSession.is_host()
	_back.pressed.connect(NetSession.ending.return_to_lobby)
	EventBus.match_finished.connect(_show_outcomes)
	EventBus.match_aborted.connect(_show_reason)


## The host decides when to go back: this only says how much is left.
func _process(delta: float) -> void:
	_remaining = maxf(_remaining - delta, 0.0)
	_countdown.text = tr("UI_RESULTS_COUNTDOWN") % ceili(_remaining)


func _show_outcomes(outcomes: Dictionary[int, StringName]) -> void:
	var player_ids: Array[int] = outcomes.keys()
	for index: int in player_ids.size():
		var outcome: StringName = outcomes[player_ids[index]]
		var character: StringName = NetSession.ending.characters.get(player_ids[index], &"")
		var has_won: bool = outcome in MatchOutcome.VICTORIES
		var cells: Array[String] = [
			_describe(player_ids[index], index),
			tr(CHARACTER_KEY % String(character).to_upper()),
			tr(OUTCOME_KEY % String(outcome).to_upper()),
			tr("UI_RESULTS_WINS") if has_won else "",
		]
		for cell: String in cells:
			_add_cell(cell, has_won)
	_open("UI_RESULTS_TITLE", "")


func _show_reason(reason: StringName) -> void:
	_open("UI_RESULTS_ABORTED", MainMenu.key_of(reason))


func _open(title: String, reason: String) -> void:
	_title.text = title
	_reason.text = reason
	_reason.visible = not reason.is_empty()
	_remaining = GameConfig.balance.results_duration
	set_process(true)
	show()


func _describe(player_id: int, index: int) -> String:
	var text: String = NetSession.ending.names.get(player_id, "")
	if text.is_empty():
		text = tr("UI_LOBBY_PLAYER") % (index + 1)
	return tr("UI_LOBBY_YOU") % text if player_id == multiplayer.get_unique_id() else text


func _add_cell(text: String, has_won: bool) -> void:
	var label: Label = Label.new()
	# Already translated, and a name is not a key.
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.text = text
	label.modulate = WINNER_COLOR if has_won else Color.WHITE
	_rows.add_child(label)
