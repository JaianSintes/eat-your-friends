class_name ItemSlots
extends VBoxContainer
## What the player carries: a line for each slot, with the one of its hand marked, and how much
## it has charged a throw (GDD §7.4).

const USUAL: StringName = &"HudText"
const MARKED: StringName = &"HudGood"

var _player: PlayerBase
var _board: ItemBoard
var _lines: Array[Label] = []

@onready var _charge: ProgressBar = $Charge


func _ready() -> void:
	hide()


func _process(_delta: float) -> void:
	# Who is captured carries nothing, and who is out of the match sees it from another player.
	visible = is_instance_valid(_player) and not _player.captivity.is_active()
	if not visible:
		return
	var keys: ItemKeys = _player.item_keys
	var pockets: Pockets = keys.pockets
	if pockets.size() != _lines.size():
		_add_lines()
	for slot: int in _lines.size():
		var item: Item = _board.find(pockets.at(slot))
		var number: int = slot + 1
		_lines[slot].text = (
			tr("UI_HUD_SLOT_EMPTY") % number
			if item == null
			else tr("UI_HUD_SLOT") % [number, tr(ItemData.name_key_of(item.id))]
		)
		_lines[slot].theme_type_variation = MARKED if slot == pockets.active else USUAL
	_charge.modulate.a = 0.0 if keys.charge() == ItemKeys.NOT_CHARGING else 1.0
	_charge.value = maxf(keys.charge(), 0.0)


## Without slots there is nothing to see.
func watch(player: PlayerBase, board: ItemBoard) -> void:
	_player = player
	_board = board
	_add_lines()


## One for each slot.
func _add_lines() -> void:
	for line: Label in _lines:
		line.queue_free()
	_lines.clear()
	for _slot: int in _player.item_keys.pockets.size():
		var line: Label = Label.new()
		line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		add_child(line)
		_lines.append(line)


## The match is over.
func stop() -> void:
	_player = null
