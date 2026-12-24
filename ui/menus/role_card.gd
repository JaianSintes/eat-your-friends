class_name RoleCard
extends PanelContainer
## What a role has to do and its ability, in few words (GDD §8.3).

const ABILITY_KEY: StringName = &"ability"
const SMELL: StringName = &"smell"

@onready var _title: Label = %Title
@onready var _text: Label = %Text
@onready var _abilities: Label = %Abilities


## The one of a character of this match.
func show_character(character: StringName) -> void:
	if character == GameConfig.CHEF:
		show_chef()
		return
	_title.text = PlayerLabel.CHARACTER_KEY % String(character).to_upper()
	_text.text = "UI_CARD_INGREDIENT"
	var ability: StringName = GameConfig.ABILITIES[character]
	_abilities.text = (
		tr("UI_HUD_USE") % [InteractionPrompt.key_name(ABILITY_KEY), describe(ability)]
	)


func show_chef() -> void:
	_title.text = PlayerLabel.CHARACTER_KEY % String(GameConfig.CHEF).to_upper()
	_text.text = "UI_CARD_CHEF"
	_abilities.text = tr("UI_HUD_USE") % [InteractionPrompt.key_name(SMELL), describe(SMELL)]


## All of them, with the ability of each one.
func show_ingredients() -> void:
	_title.text = "UI_CARD_INGREDIENTS"
	_text.text = "UI_CARD_INGREDIENT"
	var lines: PackedStringArray = []
	for character: StringName in GameConfig.ABILITIES:
		var ability: String = describe(GameConfig.ABILITIES[character])
		var line: Array[String] = [
			tr(PlayerLabel.CHARACTER_KEY % String(character).to_upper()),
			tr("UI_HUD_USE") % [InteractionPrompt.key_name(ABILITY_KEY), ability],
		]
		lines.append(tr("UI_LOBBY_INGREDIENT") % line)
	_abilities.text = "\n".join(lines)


## Its name and what it does, with the keys of now.
static func describe(ability: StringName) -> String:
	var key: String = "ABILITY_%s" % String(ability).to_upper()
	var text: String = TranslationServer.translate("%s_TEXT" % key)
	if ability == GameConfig.ABILITIES[GameConfig.INGREDIENT]:
		text = (
			text
			% [InteractionPrompt.key_name(&"disguise_1"), InteractionPrompt.key_name(&"disguise_4")]
		)
	var option: String = TranslationServer.translate("UI_HUD_ABILITY_OPTION")
	return option % [TranslationServer.translate(key), text]
