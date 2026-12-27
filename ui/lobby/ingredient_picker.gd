class_name IngredientPicker
extends VBoxContainer
## The ingredients with their ability. The ones of the others are blocked and say whose they
## are. Pressing the own one again lets it go.

signal chosen(ingredient: StringName)

## When it is false, nothing can be chosen.
var is_open: bool = true

var _buttons: Dictionary[StringName, Button] = {}


func _ready() -> void:
	for ingredient: StringName in GameConfig.CHARACTERS:
		if ingredient == GameConfig.CHEF:
			continue
		var button: Button = Button.new()
		# Already translated, and it can have the name of somebody.
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.toggle_mode = true
		button.theme_type_variation = &"ChoiceButton"
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.pressed.connect(_on_pressed.bind(ingredient))
		add_child(button)
		_buttons[ingredient] = button


## `find_name` gives how a player is called.
func show_choices(choices: LobbyChoices, find_name: Callable) -> void:
	var own_id: int = multiplayer.get_unique_id()
	for ingredient: StringName in _buttons:
		var button: Button = _buttons[ingredient]
		var owner_id: int = choices.owner_of(ingredient)
		var is_taken: bool = owner_id != 0 and owner_id != own_id
		var texts: Array[String] = [
			tr(PlayerLabel.CHARACTER_KEY % String(ingredient).to_upper()),
			tr("ABILITY_%s" % String(GameConfig.ABILITIES[ingredient]).to_upper()),
		]
		if is_taken:
			texts.append(find_name.call(owner_id))
		button.text = tr("UI_LOBBY_INGREDIENT_TAKEN" if is_taken else "UI_LOBBY_INGREDIENT") % texts
		if owner_id == own_id:
			button.text = tr("UI_LOBBY_YOU") % button.text
		button.disabled = is_taken or not is_open
		button.set_pressed_no_signal(owner_id == own_id)


## The host always answers with what there is, so the button is right again if it says no.
func _on_pressed(ingredient: StringName) -> void:
	chosen.emit(ingredient if _buttons[ingredient].button_pressed else LobbyChoices.NOTHING)
