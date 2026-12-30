class_name TrapLabel
extends VBoxContainer
## For who is in a trap, the key that it has to press now and how much is left; for the chef with
## one in its hand, whether it can put it there (GDD §7.6).

const USE: StringName = &"use_item"
const PROBLEMS: Dictionary[StringName, String] = {
	TrapPlace.TOO_NEAR: "UI_HUD_TRAP_NEAR",
	TrapPlace.NO_ROOM: "UI_HUD_TRAP_NO_ROOM",
}

var _player: PlayerBase
var _traps: TrapLink
var _board: ItemBoard

@onready var _text: Label = $Text
@onready var _progress: ProgressBar = $Progress


func _ready() -> void:
	hide()
	set_process(false)


func _process(_delta: float) -> void:
	_text.text = _describe() if is_instance_valid(_player) else ""
	visible = not _text.text.is_empty()
	_progress.visible = _traps.own_escape != null
	if _progress.visible:
		_progress.value = _traps.own_escape.progress()


## Of the player of this machine.
func watch(player: PlayerBase, services: MatchServices) -> void:
	_player = player
	_traps = services.traps
	_board = services.items.board
	set_process(true)


## The match is over.
func stop() -> void:
	set_process(false)
	hide()


func _describe() -> String:
	if _traps.own_escape != null:
		return tr("UI_HUD_TRAPPED") % KeyBindings.name_of(_traps.own_escape.next())
	var item: Item = _board.find(_player.item_keys.pockets.in_hand())
	if not Chef.is_seen_as(_player) or item == null or item.data.use != ItemData.TRAP:
		return ""
	if not _player.can_use_objects():
		return ""
	var place: Vector3 = TrapPlace.find(_player, _player.global_position, _player.input.yaw)
	var problem: StringName = TrapPlace.find_problem(_player, place)
	if not problem.is_empty():
		return tr(PROBLEMS[problem])
	return tr("UI_HUD_USE") % [KeyBindings.name_of(USE), tr("UI_HUD_TRAP_PLACE")]
