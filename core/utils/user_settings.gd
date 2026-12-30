class_name UserSettings
extends RefCounted
## What each player chooses for itself (GDD §8.4), with its file. It says nothing of the rules.
##
## Every variable of this script is a setting: it is saved with its name, and its initial value
## is the default one. Applying them is of SettingsEffects.

enum WindowMode { WINDOWED, FULLSCREEN, EXCLUSIVE }

const PATH: String = "user://settings.cfg"
## Where the old file stays if it cannot be used.
const OLD_SUFFIX: String = ".old"
## It goes up when a setting changes its meaning.
const VERSION: int = 1
const FILE: String = "file"
const VALUES: String = "settings"
## The ones of the picture (TECH_SPEC §11.2), in data/graphics/.
const QUALITIES: Array[String] = ["low", "medium", "high"]
## Lowest and highest value of the ones that are numbers.
const LIMITS: Dictionary[StringName, Vector2] = {
	&"master_volume": Vector2(0.0, 1.0),
	&"music_volume": Vector2(0.0, 1.0),
	&"sfx_volume": Vector2(0.0, 1.0),
	&"voice_volume": Vector2(0.0, 1.0),
	&"ui_volume": Vector2(0.0, 1.0),
	&"voice_threshold_db": Vector2(-70.0, -10.0),
	&"mouse_sensitivity": Vector2(0.0005, 0.01),
	&"field_of_view": Vector2(80.0, 100.0),
}
## Numbers of the game that the player can replace: with 0 nobody has chosen, and it is the one
## of data/.
const REPLACED: Array[StringName] = [&"field_of_view"]
## The only values of the ones that are chosen from a list. The empty language is the one of the
## system, and with a limit of 0 there is none.
const CHOICES: Dictionary[StringName, Array] = {
	&"language": ["", "en", "es"],
	&"quality": QUALITIES,
	&"window_mode": [WindowMode.WINDOWED, WindowMode.FULLSCREEN, WindowMode.EXCLUSIVE],
	&"resolution":
	[
		Vector2i(1280, 720),
		Vector2i(1600, 900),
		Vector2i(1920, 1080),
		Vector2i(2560, 1440),
		Vector2i(3840, 2160),
	],
	&"max_fps": [0, 30, 60, 120, 144, 240],
}

var master_volume: float = 1.0
var music_volume: float = 1.0
var sfx_volume: float = 1.0
var voice_volume: float = 1.0
var ui_volume: float = 1.0
## If not, the microphone is open and sends what is over the threshold.
var is_push_to_talk: bool = false
var voice_threshold_db: float = -45.0
## Radians for each pixel of the mouse.
var mouse_sensitivity: float = 0.0025
var is_vertical_inverted: bool = false
## The key stands up again. If not, it is held.
var is_crouch_toggled: bool = false
## Only the changed ones, as KeyBindings writes them.
var keys: Dictionary[StringName, int] = {}
## Of the ingredients, in degrees from side to side. The one of the chef is of the rules.
## GameConfig says the one of now.
var field_of_view: float = 0.0
## The camera turns with the body that rolls.
var does_view_roll: bool = true
var language: String = ""
var quality: String = "high"
var window_mode: WindowMode = WindowMode.FULLSCREEN
## Of the window. In the other modes it is the one of the screen.
var resolution: Vector2i = Vector2i(1280, 720)
## Frames per second.
var max_fps: int = 0


static func names() -> Array[StringName]:
	var found: Array[StringName] = []
	for property: Dictionary in (UserSettings as GDScript).get_script_property_list():
		if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			found.append(property["name"])
	return found


## Whether a value can be the one of that setting.
func accepts(id: StringName, value: Variant) -> bool:
	if not id in names() or typeof(value) != typeof(get(id)):
		return false
	if value is Dictionary:
		var changed: Dictionary = value
		return KeyBindings.are_valid(changed)
	if LIMITS.has(id):
		var number: float = value
		if id in REPLACED and number == 0.0:
			return true
		return is_finite(number) and number >= LIMITS[id].x and number <= LIMITS[id].y
	return not CHOICES.has(id) or value in CHOICES[id]


## Reads the file, and returns what was wrong with it. What cannot be used keeps its default.
func load_from(path: String) -> PackedStringArray:
	if not FileAccess.file_exists(path):
		return []
	var problems: PackedStringArray = []
	var file: ConfigFile = ConfigFile.new()
	if file.load(path) != OK or not _is_known(file):
		problems.append("%s cannot be read: the default settings are used" % path)
		var error: Error = DirAccess.copy_absolute(path, path + OLD_SUFFIX)
		if error != OK:
			problems.append("%s has no copy: %s" % [path, error_string(error)])
		return problems
	for id: StringName in names():
		if not file.has_section_key(VALUES, id):
			continue
		var value: Variant = file.get_value(VALUES, id)
		if value is Dictionary:
			var changed: Dictionary = value
			KeyBindings.forget_removed(changed)
		if accepts(id, value):
			set(id, value)
		else:
			problems.append("%s: %s cannot be %s" % [path, id, value])
	return problems


func save_to(path: String) -> Error:
	var file: ConfigFile = ConfigFile.new()
	file.set_value(FILE, "version", VERSION)
	for id: StringName in names():
		file.set_value(VALUES, id, get(id))
	return file.save(path)


static func _is_known(file: ConfigFile) -> bool:
	var version: Variant = file.get_value(FILE, "version", 0)
	return version is int and version == VERSION
