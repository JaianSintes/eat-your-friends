extends Node
## Loads the resources of data/ and gives access to them. They do not change during a match.

const DATA_FOLDER: String = "res://data"
const CHEF: StringName = &"chef"
## Any of them, for what all have in common (GDD §4.1).
const INGREDIENT: StringName = &"mushroom"
const CHARACTERS: Array[StringName] = [CHEF, INGREDIENT, &"potato", &"carrot", &"steak"]
## The ability of each ingredient (GDD §4.3).
const ABILITIES: Dictionary[StringName, StringName] = {
	INGREDIENT: &"camouflage",
	&"potato": &"roll",
	&"carrot": &"vision",
	&"steak": &"dash",
}

## Generated on import. In the project settings they would be asked for before that, and a
## clean clone would start with errors.
const TEXTS: String = "localization/translations.%s.translation"
const LANGUAGES: Array[String] = ["en", "es"]
const SPANISH: String = "es"
## Names of Steam for the Spanish of Spain and of Latin America.
const SPANISH_IN_STEAM: Array[String] = ["spanish", "latam"]

## The qualities of the picture (TECH_SPEC §11.2).
const QUALITIES: Array[StringName] = [&"low", &"medium", &"high"]

## Only in debug builds: start a match with less than 4 players (GDD §2.2).
var debug_allow_small_matches: bool = true
## Setting of the player: radians for each pixel of the mouse. The settings screen comes in M7.
var mouse_sensitivity: float = 0.0025
## Setting of the player: the camera turns with the body that rolls.
var does_view_roll: bool = true
## Settings of the player: if not, the microphone is open and sends what is over the threshold.
var is_push_to_talk: bool = false
var voice_threshold_db: float = -45.0
## Setting of the player. The settings screen comes in M7.
var graphics: GraphicsQuality
var balance: BalanceConfig
var characters: Dictionary[StringName, CharacterData] = {}
## By their own identifier.
var abilities: Dictionary[StringName, AbilityData] = {}


func _ready() -> void:
	for problem: String in load_texts(DATA_FOLDER) + load_data(DATA_FOLDER):
		push_error("[config] %s" % problem)
	use_quality(QUALITIES[-1])


## Loads everything and returns the problems found. Empty when everything is right.
func load_data(folder: String) -> PackedStringArray:
	var problems: PackedStringArray = []
	var path: String = folder.path_join("balance/balance_config.tres")
	balance = _load_resource(path) as BalanceConfig
	if balance == null:
		problems.append("%s is missing or is not a BalanceConfig" % path)
	else:
		problems.append_array(_with_path(path, balance.find_problems()))
	characters.clear()
	for id: StringName in CHARACTERS:
		path = folder.path_join("characters/%s.tres" % id)
		var character: CharacterData = _load_resource(path) as CharacterData
		if character == null:
			problems.append("%s is missing or is not a CharacterData" % path)
			continue
		characters[id] = character
		problems.append_array(_with_path(path, character.find_problems(id == CHEF)))
	return problems + _load_abilities(folder)


## The flashlights that already exist do not change until the next match.
func use_quality(id: StringName) -> void:
	graphics = load("%s/graphics/%s.tres" % [DATA_FOLDER, id])
	graphics.apply_to(get_viewport())


## Adds the texts of every language and returns the problems found.
func load_texts(folder: String) -> PackedStringArray:
	var problems: PackedStringArray = []
	for language: String in LANGUAGES:
		var path: String = folder.path_join(TEXTS % language)
		var texts: Translation = _load_resource(path) as Translation
		if texts == null:
			problems.append("%s is missing" % path)
		else:
			TranslationServer.add_translation(texts)
	return problems


## Nobody can stand higher than this (GDD §8.1): the chef grabs the ingredients by their centre,
## and could not reach them. All the ingredients have the same size.
func highest_floor() -> float:
	return balance.grab_max_height - characters[INGREDIENT].body_height * 0.5


## Of anybody, at any moment of the match.
func fastest_speed() -> float:
	return maxf(characters[INGREDIENT].sprint_speed, balance.chef_speed_by_phase[-1])


func allows_small_matches(is_debug_build: bool = OS.is_debug_build()) -> bool:
	return is_debug_build and debug_allow_small_matches


## The engine already uses the language of the system. Spanish wins if Steam has it.
func use_language_of_steam(language: String) -> void:
	if language in SPANISH_IN_STEAM:
		TranslationServer.set_locale(SPANISH)


func _load_abilities(folder: String) -> PackedStringArray:
	var problems: PackedStringArray = []
	abilities.clear()
	for id: StringName in ABILITIES.values():
		var path: String = folder.path_join("abilities/%s.tres" % id)
		var ability: AbilityData = _load_resource(path) as AbilityData
		if ability == null:
			problems.append("%s is missing or is not an AbilityData" % path)
			continue
		abilities[id] = ability
		problems.append_array(_with_path(path, ability.find_problems(id)))
	return problems


func _load_resource(path: String) -> Resource:
	return ResourceLoader.load(path) if ResourceLoader.exists(path) else null


func _with_path(path: String, problems: PackedStringArray) -> PackedStringArray:
	var result: PackedStringArray = []
	for problem: String in problems:
		result.append("%s: %s" % [path, problem])
	return result
