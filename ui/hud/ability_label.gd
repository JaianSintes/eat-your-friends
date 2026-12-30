class_name AbilityLabel
extends VBoxContainer
## The ability of the local player: its key, or how long it has to wait.

const ACTION: StringName = &"ability"
const SOUNDS: SoundLibrary = preload(SoundLibrary.PATH)

var _abilities: AbilityLink
var _player: PlayerBase

@onready var _text: Label = $Text
@onready var _choose: Label = $Choose
@onready var _progress: ProgressBar = $Progress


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
	_progress.value = _player.ability_keys.progress(own)
	_progress.modulate.a = 1.0 if own.is_preparing else 0.0
	_choose.visible = not own.options().is_empty() and not own.is_active
	_choose.text = tr("UI_HUD_ABILITY_CHOOSE") % KeyBindings.name_of(ACTION)
	var left: float = _abilities.cooldowns.left_of(_player.player_id)
	if own.is_active and own.lasts():
		_text.text = tr("UI_HUD_ABILITY_STOP") % KeyBindings.name_of(ACTION)
	elif left > 0.0:
		_text.text = tr("UI_HUD_ABILITY_WAIT") % [ability_name, ceili(left)]
	else:
		var format: String = "UI_HUD_HOLD" if own.hold_time() > 0.0 else "UI_HUD_USE"
		_text.text = tr(format) % [KeyBindings.name_of(ACTION), ability_name]


func watch(player: PlayerBase, abilities: AbilityLink) -> void:
	_player = player
	_abilities = abilities
	abilities.failed.connect(_on_failed)


## The match is over.
func stop() -> void:
	set_process(false)
	hide()


func _on_failed() -> void:
	AudioManager.play(SOUNDS.find(SoundLibrary.ABILITY_FAILED))
