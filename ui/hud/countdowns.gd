class_name Countdowns
extends VBoxContainer
## Seconds left of the exit and of the last survivor, only while they count, and whether the alarm of
## a fire is on (GDD §8.2). The host decides when they end: this only shows it.

const SOUNDS: SoundLibrary = preload(SoundLibrary.PATH)

## The alarm is not the same for it.
var is_of_the_chef: bool = false

var _exit_left: float = 0.0
var _survivor_left: float = 0.0
var _survivor_text: String = ""

@onready var _exit: Label = $Exit
@onready var _survivor: Label = $Survivor
@onready var _alarm: Label = $Alarm


func _ready() -> void:
	EventBus.exit_opened.connect(func(duration: float) -> void: _exit_left = duration)
	EventBus.exit_closed.connect(func() -> void: _exit_left = 0.0)
	EventBus.fire_stage_changed.connect(_on_fire_stage_changed)
	_alarm.hide()
	_process(0.0)


func _process(delta: float) -> void:
	_exit_left = maxf(_exit_left - delta, 0.0)
	_survivor_left = maxf(_survivor_left - delta, 0.0)
	_exit.visible = _exit_left > 0.0
	_survivor.visible = _survivor_left > 0.0
	if _exit.visible:
		_exit.text = tr("UI_HUD_EXIT_OPEN") % ceili(_exit_left)
	if _survivor.visible:
		_survivor.text = tr(_survivor_text) % ceili(_survivor_left)


## `is_me`: the local player is the last one, and it also hears it.
func start_survivor(duration: float, is_me: bool) -> void:
	_survivor_left = duration
	_survivor_text = "UI_HUD_LAST_SURVIVOR_ME" if is_me else "UI_HUD_LAST_SURVIVOR"
	if is_me:
		AudioManager.play(SOUNDS.find(SoundLibrary.LAST_SURVIVOR))


## The chef has just got the position of the local player.
func pulse() -> void:
	AudioManager.play(SOUNDS.find(SoundLibrary.REVEALED))


## The match is over.
func stop() -> void:
	set_process(false)
	hide()


func _on_fire_stage_changed(stage: StringName) -> void:
	_alarm.visible = stage == FireRules.ALARM
	_alarm.text = tr("UI_HUD_ALARM_CHEF" if is_of_the_chef else "UI_HUD_ALARM")
