class_name ItemSlots
extends VBoxContainer
## What the player carries: a line for each slot, with the one of its hand marked, and how much
## it has charged a throw (GDD §7.4).

const USUAL: StringName = &"HudText"
const MARKED: StringName = &"HudGood"

var _keys: ItemKeys
var _board: ItemBoard
var _lines: Array[Label] = []

@onready var _charge: ProgressBar = $Charge


func _ready() -> void:
	hide()


func _process(_delta: float) -> void:
	if not is_instance_valid(_keys) or _keys.pockets == null:
		hide()
		return
	var pockets: Pockets = _keys.pockets
	for slot: int in _lines.size():
		var item: Item = _board.find(pockets.at(slot))
		var number: int = slot + 1
		_lines[slot].text = (
			tr("UI_HUD_SLOT_EMPTY") % number
			if item == null
			else tr("UI_HUD_SLOT") % [number, tr(ItemData.name_key_of(item.id))]
		)
		_lines[slot].theme_type_variation = MARKED if slot == pockets.active else USUAL
	_charge.modulate.a = 0.0 if _keys.charge() == ItemKeys.NOT_CHARGING else 1.0
	_charge.value = maxf(_keys.charge(), 0.0)


func watch(keys: ItemKeys, board: ItemBoard) -> void:
	_keys = keys
	_board = board
	for line: Label in _lines:
		line.queue_free()
	_lines.clear()
	if keys.pockets == null:
		return
	for _slot: int in keys.pockets.size():
		var line: Label = Label.new()
		line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		add_child(line)
		_lines.append(line)
	show()


func stop() -> void:
	_keys = null
