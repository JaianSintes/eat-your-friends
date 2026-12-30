class_name UseLabel
extends Label
## What the local player can do now with what it has in its hand, and how much of the fire the chef
## has put out (GDD §8.2).

const ACTION: StringName = &"use_item"
## The texts that say why it cannot: without the key.
const REASON: String = "UI_HUD_CANNOT_"

var _player: PlayerBase
var _uses: UseLink
var _extinguisher: ExtinguisherLink

@onready var _progress: ProgressBar = $Progress


func _ready() -> void:
	hide()
	set_process(false)


func _process(_delta: float) -> void:
	var hint: StringName = _uses.find_hint(_player) if is_instance_valid(_player) else &""
	visible = not hint.is_empty()
	if hint.begins_with(REASON):
		text = tr(hint)
	elif visible:
		text = tr("UI_HUD_USE") % [KeyBindings.name_of(ACTION), tr(hint)]
	_progress.value = _extinguisher.progress_of(_player)
	_progress.visible = _progress.value > 0.0


## Of the player of this machine.
func watch(player: PlayerBase, uses: UseLink, extinguisher: ExtinguisherLink) -> void:
	_player = player
	_uses = uses
	_extinguisher = extinguisher
	set_process(true)


## The match is over.
func stop() -> void:
	set_process(false)
	hide()
