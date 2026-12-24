class_name SmellLabel
extends Label
## The smell of the chef of this machine: its key, or how long it has to wait. Provisional, until
## the HUD of M7.

const ACTION: StringName = &"smell"

var _smell: SmellLink
var _capture: CaptureLink


func _ready() -> void:
	hide()
	set_process(false)


func _process(_delta: float) -> void:
	# With somebody in its arms it cannot smell.
	visible = _capture.players_in(CaptureRules.Status.CARRIED).is_empty()
	if _smell.is_smelling():
		text = tr("UI_HUD_SMELLING")
	elif _smell.cooldown_left > 0.0:
		text = tr("UI_HUD_ABILITY_WAIT") % [tr("ABILITY_SMELL"), ceili(_smell.cooldown_left)]
	else:
		text = tr("UI_HUD_USE") % [InteractionPrompt.key_name(ACTION), tr("ABILITY_SMELL")]


## Only in the machine of the chef.
func watch(smell: SmellLink, capture: CaptureLink) -> void:
	_smell = smell
	_capture = capture
	set_process(true)


## The match is over.
func stop() -> void:
	set_process(false)
	hide()
