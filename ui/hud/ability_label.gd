class_name AbilityLabel
extends VBoxContainer
## The ability of the local player: its key, or how long it has to wait. Provisional, until the
## HUD of M7.

const ACTION: StringName = &"ability"
## There is nothing to use it on.
const FAILED_NOTES: Array[float] = [220.0, 165.0]
const NOTE_SECONDS: float = 0.12

var _abilities: AbilityLink
var _player: PlayerBase

@onready var _text: Label = $Text
@onready var _sound: AudioStreamPlayer = $Sound


func _ready() -> void:
	hide()


func _process(_delta: float) -> void:
	var has_player: bool = is_instance_valid(_player) and not _player.captivity.is_active()
	var ability: StringName = _abilities.ability_of(_player.player_id) if has_player else &""
	visible = not ability.is_empty()
	if not visible:
		return
	var ability_name: String = tr("ABILITY_%s" % ability.to_upper())
	var own: Ability = _abilities.find_ability(_player.player_id)
	if not own.option_text().is_empty():
		ability_name = tr("UI_HUD_ABILITY_OPTION") % [ability_name, tr(own.option_text())]
	var left: float = _abilities.cooldowns.left_of(_player.player_id)
	if own.is_active and own.lasts():
		_text.text = tr("UI_HUD_ABILITY_STOP") % InteractionPrompt.key_name(ACTION)
	elif left > 0.0:
		_text.text = tr("UI_HUD_ABILITY_WAIT") % [ability_name, ceili(left)]
	else:
		_text.text = tr("UI_HUD_USE") % [InteractionPrompt.key_name(ACTION), ability_name]


func watch(player: PlayerBase, abilities: AbilityLink) -> void:
	_player = player
	_abilities = abilities
	abilities.failed.connect(_on_failed)


## The match is over.
func stop() -> void:
	set_process(false)
	hide()


func _on_failed() -> void:
	_sound.stream = Tone.create(FAILED_NOTES, NOTE_SECONDS)
	_sound.play()
