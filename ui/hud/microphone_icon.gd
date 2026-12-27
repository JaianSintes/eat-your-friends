class_name MicrophoneIcon
extends Control
## Whether the own microphone is open, waits for its key, speaks or is silenced. Drawn here,
## without an image, and with a dark edge so that it is seen over anything. Its shapes overlap, so
## no colour is translucent.

enum Look { OPEN, CLOSED, SPEAKING, SILENCED }

## In the theme, with its colours.
const TYPE: StringName = &"MicrophoneIcon"
const COLORS: Dictionary[Look, StringName] = {
	Look.OPEN: &"open",
	Look.CLOSED: &"closed",
	Look.SPEAKING: &"speaking",
	Look.SILENCED: &"silenced",
}
const LINE: float = 0.08
const EDGE: float = 0.05

var look: Look = Look.OPEN

var _voice: VoiceChat


func _process(_delta: float) -> void:
	var now: Look = Look.CLOSED if GameConfig.settings.is_push_to_talk else Look.OPEN
	if _voice.is_silenced():
		now = Look.SILENCED
	elif _voice.is_speaking():
		now = Look.SPEAKING
	if now != look:
		look = now
		queue_redraw()


func _draw() -> void:
	_draw_shape(get_theme_color(&"edge", TYPE), EDGE * size.y)
	_draw_shape(get_theme_color(COLORS[look], TYPE), 0.0)


## In parts of its own size, so that it can have any. `edge` is added on each side.
func _draw_shape(color: Color, edge: float) -> void:
	var line: float = LINE * size.y + edge * 2.0
	var radius: float = 0.14 * size.x + edge
	draw_line(_at(0.5, 0.2), _at(0.5, 0.45), color, radius * 2.0)
	draw_circle(_at(0.5, 0.2), radius, color)
	draw_circle(_at(0.5, 0.45), radius, color)
	draw_arc(_at(0.5, 0.45), 0.28 * size.x, 0.0, PI, 16, color, line)
	draw_line(_at(0.5, 0.73), _at(0.5, 0.9), color, line)
	draw_line(_at(0.3, 0.9), _at(0.7, 0.9), color, line)
	if look == Look.SILENCED:
		draw_line(_at(0.15, 0.1), _at(0.85, 0.9), color, line)


func watch(voice: VoiceChat) -> void:
	_voice = voice


func _at(x: float, y: float) -> Vector2:
	return Vector2(x, y) * size
