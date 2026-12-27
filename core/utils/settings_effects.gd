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
	# The size and the place of a window are the ones of what is inside its frame.
	var frame: Vector2i = window.get_size_with_decorations() - window.size
	var corner: Vector2i = window.position - window.get_position_with_decorations()
	var place: Rect2i = place_in(room, settings.resolution, frame, corner)
	window.size = place.size
	window.position = place.position


## Where what is inside the window goes, so that all of its frame is in the room and centred.
## `corner` is the part of the frame over it and to its left.
static func place_in(room: Rect2i, size: Vector2i, frame: Vector2i, corner: Vector2i) -> Rect2i:
	var inside: Vector2i = fit(size, room.size - frame)
	var margin: Vector2 = Vector2(room.size - inside - frame) * 0.5
	return Rect2i(room.position + Vector2i(margin) + corner, inside)


## The size with its proportions, as big as there is room for.
static func fit(size: Vector2i, room: Vector2i) -> Vector2i:
	var scale: float = minf(1.0, minf(float(room.x) / size.x, float(room.y) / size.y))
	return Vector2i(Vector2(size) * scale)
