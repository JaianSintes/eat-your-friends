class_name PerfReference
extends Node3D
## Performance scene of TECH_SPEC §11.3. Until the kitchen exists it is a plain room.
##
## tools/measure.py runs it with --measure=<seconds>. --no-outline shows what the outline costs.

const MEASURE: String = "--measure="
const NO_OUTLINE: String = "--no-outline"
const COLORS: Array[Color] = [
	Color("#FFFFFF"), Color("#D9442F"), Color("#C9923E"), Color("#F0852D"), Color("#F29BA8")
]
const CIRCLE_RADIUS: float = 1.6
## Shaders and shadows are prepared in the first frames: they are not part of the game.
const WARM_UP: float = 3.0
const LAPS_PER_SECOND: float = 0.05
const NEAREST: float = 3.0
## Beyond 6 m the outline reaches its limit in metres.
const FARTHEST: float = 12.0
const BYTES_PER_MIB: float = 1048576.0

var _duration: float = 0.0
var _elapsed: float = 0.0
var _last_frame: int = 0
var _triangles: int = 0
var _stats: FrameStats = FrameStats.new()

@onready var _camera: Camera3D = $Camera


func _ready() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	for argument: String in arguments:
		if argument.begins_with(MEASURE):
			_duration = argument.trim_prefix(MEASURE).to_float()
	for index: int in COLORS.size():
		var character: PerfCharacter = PerfCharacter.new()
		character.tint = COLORS[index]
		character.has_outline = not arguments.has(NO_OUTLINE)
		var angle: float = TAU * index / COLORS.size()
		character.position = Vector3(sin(angle), 0.0, cos(angle)) * CIRCLE_RADIUS
		character.rotation.y = angle
		add_child(character)
		_triangles += character.triangle_count
	# High quality of TECH_SPEC §11.2.
	get_viewport().msaa_3d = Viewport.MSAA_4X
	if _duration > 0.0:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		print("PERF_PID %d" % OS.get_process_id())


func _process(delta: float) -> void:
	_elapsed += delta
	_move_camera()
	var now: int = Time.get_ticks_usec()
	if _duration > 0.0 and _elapsed > WARM_UP:
		_stats.add((now - _last_frame) / 1000.0)
		if _elapsed > WARM_UP + _duration:
			_finish()
	_last_frame = now


static func is_requested(arguments: PackedStringArray) -> bool:
	for argument: String in arguments:
		if argument.begins_with(MEASURE):
			return true
	return false


## The same route every time: around the characters, from near to far.
func _move_camera() -> void:
	var angle: float = _elapsed * LAPS_PER_SECOND * TAU
	var distance: float = lerpf(NEAREST, FARTHEST, 0.5 - 0.5 * cos(angle * 2.0))
	_camera.position = Vector3(sin(angle) * distance, 1.3, cos(angle) * distance)
	_camera.look_at(Vector3.UP * 0.5)


func _finish() -> void:
	set_process(false)
	var size: Vector2i = get_window().size
	var memory: int = RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_VIDEO_MEM_USED
	)
	var result: Dictionary = {
		"gpu": RenderingServer.get_video_adapter_name(),
		"size": "%dx%d" % [size.x, size.y],
		"triangles": _triangles,
		"frames": _stats.count(),
		"average_ms": _stats.average(),
		"slowest_ms": _stats.slowest_average(),
		"vram_mib": memory / BYTES_PER_MIB,
	}
	print("PERF_RESULT %s" % JSON.stringify(result))
	get_tree().quit()
