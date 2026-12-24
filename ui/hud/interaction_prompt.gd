class_name InteractionPrompt
extends VBoxContainer
## Says which key uses the object in front of the player, and how much is left.

const ACTION: StringName = &"interact"

var _interactor: Interactor

@onready var _text: Label = $Text
@onready var _progress: ProgressBar = $Progress


func _ready() -> void:
	hide()


func _process(_delta: float) -> void:
	var target: Interactable = _interactor.target if is_instance_valid(_interactor) else null
	visible = target != null
	if target == null:
		return
	var format: String = "UI_HUD_HOLD" if target.hold_time > 0.0 else "UI_HUD_USE"
	_text.text = tr(format) % [key_name(), tr(target.prompt)]
	_progress.visible = target.hold_time > 0.0
	_progress.value = _interactor.progress()


func watch(interactor: Interactor) -> void:
	_interactor = interactor


static func key_name(action: StringName = ACTION) -> String:
	for event: InputEvent in InputMap.action_get_events(action):
		var key: InputEventKey = event as InputEventKey
		if key != null:
			return key.as_text_physical_keycode()
	return ""
