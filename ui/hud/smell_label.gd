class_name SmellLabel
extends Label
## The smell of the chef of this machine: its key, how long it has to wait, or that there is no
## trail around it. Also why its keys do nothing while it is stunned.

const ACTION: StringName = &"smell"

var _smell: SmellLink
var _capture: CaptureLink
## Seconds in which it still says that there was nothing.
var _nothing_left: float = 0.0
var _nothing_text: String = ""


func _ready() -> void:
	hide()
	set_process(false)


func _process(delta: float) -> void:
	_nothing_left -= delta
	# With somebody in its arms it cannot smell, and neither can it in disguise.
	var chef: Chef = _capture.find_chef() as Chef
	var is_masked: bool = chef != null and chef.is_masked()
	visible = _capture.players_in(CaptureRules.Status.CARRIED).is_empty() and not is_masked
	if chef != null and chef.dizziness.is_active:
		text = tr("UI_HUD_STUNNED")
	elif _smell.is_smelling():
		text = tr("UI_HUD_SMELLING")
	elif _nothing_left > 0.0:
		text = tr(_nothing_text)
	elif _smell.cooldown_left > 0.0:
		text = tr("UI_HUD_ABILITY_WAIT") % [tr("ABILITY_SMELL"), ceili(_smell.cooldown_left)]
	else:
		text = tr("UI_HUD_USE") % [KeyBindings.name_of(ACTION), tr("ABILITY_SMELL")]


## Only in the machine of the chef.
func watch(smell: SmellLink, capture: CaptureLink) -> void:
	_smell = smell
	_capture = capture
	EventBus.smell_revealed.connect(_on_revealed)
	smell.smelt_burning.connect(_say_nothing.bind("UI_HUD_SMELL_BURNING"))
	set_process(true)


## The match is over.
func stop() -> void:
	set_process(false)
	hide()


## As long as the trails would have been seen.
func _on_revealed(player_ids: PackedInt32Array) -> void:
	_nothing_left = 0.0
	if player_ids.is_empty():
		_say_nothing("UI_HUD_SMELL_NOTHING")


func _say_nothing(why: String) -> void:
	_nothing_text = why
	_nothing_left = GameConfig.balance.smell_reveal_duration
