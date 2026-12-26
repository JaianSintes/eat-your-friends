class_name SettingsEffects
extends RefCounted
## Makes the settings of the player be seen and heard. The rest of them, like the sensitivity of
## the mouse, are read by who uses them.

const VOLUMES: Dictionary[StringName, StringName] = {
	&"master_volume": &"Master",
	&"music_volume": &"Music",
	&"sfx_volume": &"SFX",
	&"voice_volume": &"Voice",
	&"ui_volume": &"UI",
}
const WINDOW: Array[StringName] = [&"window_mode", &"resolution"]
const MODES: Dictionary[UserSettings.WindowMode, Window.Mode] = {
	UserSettings.WindowMode.WINDOWED: Window.MODE_WINDOWED,
	UserSettings.WindowMode.FULLSCREEN: Window.MODE_FULLSCREEN,
	UserSettings.WindowMode.EXCLUSIVE: Window.MODE_EXCLUSIVE_FULLSCREEN,
}


static func apply_volume(settings: UserSettings, id: StringName) -> void:
	var volume: float = settings.get(id)
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(VOLUMES[id]), volume)


## In a window, centred and never bigger than the screen.
static func apply_window(settings: UserSettings, window: Window) -> void:
	window.mode = MODES[settings.window_mode]
	if settings.window_mode != UserSettings.WindowMode.WINDOWED:
		return
	var room: Rect2i = DisplayServer.screen_get_usable_rect(window.current_screen)
	window.size = fit(settings.resolution, room.size)
	window.move_to_center()


## The size with its proportions, as big as there is room for.
static func fit(size: Vector2i, room: Vector2i) -> Vector2i:
	var scale: float = minf(1.0, minf(float(room.x) / size.x, float(room.y) / size.y))
	return Vector2i(Vector2(size) * scale)
