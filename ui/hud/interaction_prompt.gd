class_name InteractionPrompt
extends VBoxContainer
## Says which key uses the object in front of the player, and how much is left.

## The keys of the ingredients and of the chef.
const ACTION: StringName = &"interact"
const ACTION_OF_THE_CHEF: StringName = &"grab"

var _interactor: Interactor

@onready var _text: Label = $Text
@onready var _progress: ProgressBar = $Progress


func _ready() -> void:
	hide()


func _process(_delta: float) -> void:
	var can_use: bool = is_instance_valid(_interactor) and not _interactor.is_key_taken
	var target: Interactable = _interactor.target if can_use else null
	var note: String = _interactor.note if is_instance_valid(_interactor) else ""
	visible = target != null or not note.is_empty()
	if not visible:
		return
	var action: StringName = ACTION_OF_THE_CHEF if _interactor.is_of_the_chef else ACTION
	if target == null:
		_text.text = tr("UI_HUD_USE") % [KeyBindings.name_of(action), tr(note)]
		_progress.hide()
		return
	var format: String = "UI_HUD_HOLD" if target.hold_time > 0.0 else "UI_HUD_USE"
	var what: String = tr(target.prompt)
	if not target.prompt_detail.is_empty():
		what = what % tr(target.prompt_detail)
	_text.text = tr(format) % [KeyBindings.name_of(action), what]
	_progress.visible = target.hold_time > 0.0
	_progress.value = _interactor.progress()


func watch(interactor: Interactor) -> void:
	_interactor = interactor
