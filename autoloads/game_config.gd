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

## The sizes that the ingredients can have, in percent, until the author chooses one (GDD §4.1).
const SIZES: Array[int] = [75, 65, 50]

const ITEMS_FOLDER: String = "items"
const MISSIONS_FOLDER: String = "missions"

## The theme of the interface names no font, for the same reason as the texts.
const FONT: String = "res://assets/fonts/ui_font_grandstander.ttf"
## One of the styles of the theme for each thickness of the font.
const FONT_USERS: Array[StringName] = [&"Label", &"ScreenTitle"]
## Generated on import. In the project settings they would be asked for before that, and a
## clean clone would start with errors.
const TEXTS: String = "localization/translations.%s.translation"
const LANGUAGES: Array[String] = ["en", "es"]
const SPANISH: String = "es"
## Names of Steam for the Spanish of Spain and of Latin America.
const SPANISH_IN_STEAM: Array[String] = ["spanish", "latam"]

## The group of the lights that the players carry.
const FLASHLIGHTS: StringName = &"flashlights"

## Seconds from a change of the settings until they are saved.
const SAVE_DELAY: float = 1.0

## Only in debug builds: start a match with less than 4 players (GDD §2.2).
var debug_allow_small_matches: bool = true
## Only in debug builds: one of `SIZES` for the matches that this machine hosts. 0 is the one of
## the balance.
var debug_ingredient_size: int = 0
## What the player chooses for itself. It is changed with `change_setting`.
var settings: UserSettings = UserSettings.new()
var graphics: GraphicsQuality
var balance: BalanceConfig
var characters: Dictionary[StringName, CharacterData] = {}
## By their percent.
var sizes: Dictionary[int, IngredientSize] = {}
## The one that all the ingredients have now.
var ingredient_size: IngredientSize
## The objects that the players can carry, by the name of their file.
var items: Dictionary[StringName, ItemData] = {}
## The ones that the veteran gives, by the name of their file.
var missions: Dictionary[StringName, MissionData] = {}
## By their own identifier.
var abilities: Dictionary[StringName, AbilityData] = {}
## How the voice of who imitates another one changes.
var voice_filter: VoiceFilterData

## Where the settings are kept. Empty in tests, captures and local instances: they always have the
## default ones, and leave the window as it is.
var _settings_path: String = ""
var _system_locale: String = ""
## The limit that the process starts with: the tools give one to the instances. 0 is none.
var _starting_max_fps: int = 0
var _has_changes: bool = false


func _ready() -> void:
	for problem: String in load_texts(DATA_FOLDER) + load_data(DATA_FOLDER):
		push_error("[config] %s" % problem)
	_load_font()
	_system_locale = TranslationServer.get_locale()
	_starting_max_fps = Engine.max_fps
	if SteamService.is_wanted():
		_settings_path = UserSettings.PATH
	start_settings(_settings_path)


func _exit_tree() -> void:
	save_settings()


## Reads the settings and applies all of them.
func start_settings(path: String) -> void:
	_settings_path = path
	settings = UserSettings.new()
	for problem: String in settings.load_from(path):
		push_warning("[config] %s" % problem)
	for id: StringName in UserSettings.names():
		_apply(id)


## It is seen or heard at once, and saved a bit later: a slider changes many times. Returns false
## if it cannot have that value.
func change_setting(id: StringName, value: Variant) -> bool:
	if not settings.accepts(id, value):
		return false
	settings.set(id, value)
	_apply(id)
	EventBus.settings_changed.emit(id)
	if not _has_changes and is_inside_tree():
		get_tree().create_timer(SAVE_DELAY).timeout.connect(save_settings)
	_has_changes = true
	return true


func save_settings() -> void:
	if not _has_changes:
		return
	_has_changes = false
	if _settings_path.is_empty():
		return
	var error: Error = settings.save_to(_settings_path)
	if error != OK:
		push_warning("[config] the settings were not saved: %s" % error_string(error))


## From side to side, in degrees. Only the ingredients can choose another one.
func field_of_view(data: CharacterData) -> float:
	var is_fixed: bool = settings.field_of_view == 0.0 or data == characters.get(CHEF)
	return data.fov_horizontal if is_fixed else settings.field_of_view


## Loads everything and returns the problems found. Empty when everything is right.
func load_data(folder: String) -> PackedStringArray:
	var problems: PackedStringArray = []
	var path: String = folder.path_join("balance/balance_config.tres")
	balance = DataFiles.load_one(path) as BalanceConfig
	if balance == null:
		problems.append("%s is missing or is not a BalanceConfig" % path)
	else:
		problems.append_array(DataFiles.with_path(path, balance.find_problems()))
	path = folder.path_join("voice/voice_filter.tres")
	voice_filter = DataFiles.load_one(path) as VoiceFilterData
	if voice_filter == null:
		problems.append("%s is missing or is not a VoiceFilterData" % path)
	characters.clear()
	for id: StringName in CHARACTERS:
		path = folder.path_join("characters/%s.tres" % id)
		var character: CharacterData = DataFiles.load_one(path) as CharacterData
		if character == null:
			problems.append("%s is missing or is not a CharacterData" % path)
			continue
		characters[id] = character
	problems.append_array(_load_sizes(folder))
	if balance != null and not use_ingredient_size(balance.ingredient_size):
		problems.append("ingredient_size is not one of the sizes of the ingredients")
	for id: StringName in characters:
		path = folder.path_join("characters/%s.tres" % id)
		problems.append_array(DataFiles.with_path(path, characters[id].find_problems(id == CHEF)))
	problems.append_array(_load_abilities(folder))
	problems.append_array(_load_items(folder.path_join(ITEMS_FOLDER)))
	return problems + _load_missions(folder.path_join(MISSIONS_FOLDER))


## All the machines of a match have to use the same one. Returns false if there is no such size.
func use_ingredient_size(percent: int) -> bool:
	if not sizes.has(percent):
		return false
	ingredient_size = sizes[percent]
	for id: StringName in characters:
		if id != CHEF:
			ingredient_size.apply_to(characters[id])
	return true


## In percent, for the matches that this machine hosts.
func wanted_ingredient_size(is_debug_build: bool = OS.is_debug_build()) -> int:
	var is_chosen: bool = is_debug_build and sizes.has(debug_ingredient_size)
	return debug_ingredient_size if is_chosen else balance.ingredient_size


func use_quality(id: String) -> void:
	graphics = load("%s/graphics/%s.tres" % [DATA_FOLDER, id])
	graphics.apply_to(get_viewport())
	# The new ones take it when they appear.
	get_tree().set_group(FLASHLIGHTS, &"shadow_enabled", graphics.has_flashlight_shadow)


## Adds the texts of every language and returns the problems found.
func load_texts(folder: String) -> PackedStringArray:
	var problems: PackedStringArray = []
	for language: String in LANGUAGES:
		var path: String = folder.path_join(TEXTS % language)
		var texts: Translation = DataFiles.load_one(path) as Translation
		if texts == null:
			problems.append("%s is missing" % path)
		else:
			TranslationServer.add_translation(texts)
	return problems


## Of anybody, at any moment of the match.
func fastest_speed() -> float:
	return maxf(characters[INGREDIENT].sprint_speed, balance.chef_speed_by_phase[-1])


func allows_small_matches(is_debug_build: bool = OS.is_debug_build()) -> bool:
	return is_debug_build and debug_allow_small_matches


## The engine already uses the language of the system. Spanish wins if Steam has it.
func use_language_of_steam(language: String) -> void:
	if language in SPANISH_IN_STEAM:
		_system_locale = SPANISH
		_apply(&"language")


func _load_font() -> void:
	var font: Font = DataFiles.load_one(FONT) as Font
	if font == null:
		push_error("[config] %s is missing" % FONT)
		return
	var theme: Theme = ThemeDB.get_project_theme()
	for user: StringName in FONT_USERS:
		(theme.get_font(&"font", user) as FontVariation).base_font = font


func _apply(id: StringName) -> void:
	if SettingsEffects.VOLUMES.has(id):
		SettingsEffects.apply_volume(settings, id)
	elif id == &"language":
		var chosen: String = settings.language
		TranslationServer.set_locale(_system_locale if chosen.is_empty() else chosen)
	elif id == &"keys":
		KeyBindings.apply(settings.keys)
	elif id == &"quality":
		use_quality(settings.quality)
	elif id == &"max_fps":
		Engine.max_fps = settings.max_fps if settings.max_fps > 0 else _starting_max_fps
	elif id in SettingsEffects.WINDOW and not _settings_path.is_empty():
		SettingsEffects.apply_window(settings, get_window())


func _load_sizes(folder: String) -> PackedStringArray:
	var problems: PackedStringArray = []
	sizes.clear()
	for percent: int in SIZES:
		var path: String = folder.path_join("characters/sizes/size_%d.tres" % percent)
		var size: IngredientSize = DataFiles.load_one(path) as IngredientSize
		if size == null:
			problems.append("%s is missing or is not an IngredientSize" % path)
			continue
		sizes[percent] = size
		problems.append_array(DataFiles.with_path(path, size.find_problems()))
	return problems


func _load_abilities(folder: String) -> PackedStringArray:
	var problems: PackedStringArray = []
	abilities.clear()
	for id: StringName in ABILITIES.values():
		var path: String = folder.path_join("abilities/%s.tres" % id)
		var ability: AbilityData = DataFiles.load_one(path) as AbilityData
		if ability == null:
			problems.append("%s is missing or is not an AbilityData" % path)
			continue
		abilities[id] = ability
		problems.append_array(DataFiles.with_path(path, ability.find_problems(id)))
	return problems


func _load_items(folder: String) -> PackedStringArray:
	var problems: PackedStringArray = []
	items.clear()
	var found: Dictionary[StringName, Resource] = DataFiles.load_all(folder)
	for id: StringName in found:
		items[id] = found[id] as ItemData
		if items[id] == null:
			items.erase(id)
			problems.append("%s of %s is not an ItemData" % [id, folder])
		else:
			problems.append_array(
				DataFiles.with_path(folder.path_join(id), items[id].find_problems())
			)
	if items.is_empty():
		problems.append("there are no objects in %s" % folder)
	return problems


func _load_missions(folder: String) -> PackedStringArray:
	missions.clear()
	var problems: PackedStringArray = []
	var found: Dictionary[StringName, Resource] = DataFiles.load_all(folder)
	for id: StringName in found:
		missions[id] = found[id] as MissionData
		var its_problems: PackedStringArray = missions[id].find_problems()
		problems.append_array(DataFiles.with_path(folder.path_join(id), its_problems))
	return problems
