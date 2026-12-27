class_name PerfReference
extends Node3D
## Performance scene of TECH_SPEC §11.3: the camera goes round the whole kitchen with a
## flashlight that is on, behind five characters: the ones that have a model, and stand-ins with
## the same budget for the others.
##
## tools/measure.py runs it with --measure=<seconds>. --no-outline shows what the outline costs.

const MEASURE: String = "--measure="
const NO_OUTLINE: String = "--no-outline"
## Of the stand-ins.
const COLORS: Dictionary[StringName, Color] = {
	&"chef": Color("#FFFFFF"),
	&"carrot": Color("#F0852D"),
	&"steak": Color("#F29BA8"),
}
## Shaders and shadows are prepared in the first frames: they are not part of the game.
const WARM_UP: float = 3.0
## A lap takes less than the 60 seconds of a measurement.
const SPEED: float = 5.0
const EYES: float = 1.7
## Metres from the camera to the first character, and from each one to the next.
const NEAREST: float = 2.0
const GAP: float = 1.0
## To the sides, so that they do not hide each other.
const SPREAD: float = 0.6
## Which character has the steam of the chef, and at how many metres from the floor: in the middle
## of the picture. Over the head of the chef, the nearest one, it would be out of it.
const STEAMING: int = 2
const STEAM_HEIGHT: float = 0.9
const BYTES_PER_MIB: float = 1048576.0

var _duration: float = 0.0
var _elapsed: float = 0.0
var _last_frame: int = 0
var _triangles: int = 0
var _stats: FrameStats = FrameStats.new()
var _route: Curve3D = Curve3D.new()
var _characters: Array[Node3D] = []

@onready var _camera: Camera3D = $Camera


func _ready() -> void:
	# Everything moves in each frame.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	for argument: String in arguments:
		if argument.begins_with(MEASURE):
			_duration = argument.trim_prefix(MEASURE).to_float()
	var has_outline: bool = not arguments.has(NO_OUTLINE)
	for id: StringName in GameConfig.CHARACTERS:
		if GameConfig.characters[id].model != null:
			_add_model(GameConfig.characters[id], has_outline)
		else:
			_add_stand_in(COLORS[id], has_outline)
	_add_steam(_characters[STEAMING])
	# The same corners as the tour of the instances, as a closed route.
	for corner: Vector2 in TourInput.CORNERS + PackedVector2Array([TourInput.CORNERS[0]]):
		_route.add_point(Vector3(corner.x, 0.0, corner.y))
	_move()
	# With the default settings, that have the high quality and no limit of frames.
	GameConfig.start_settings("")
	if _duration > 0.0:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		print("PERF_PID %d" % OS.get_process_id())


func _process(delta: float) -> void:
	_elapsed += delta
	_move()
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


func _add_stand_in(color: Color, has_outline: bool) -> void:
	var character: PerfCharacter = PerfCharacter.new()
	character.tint = color
	character.has_outline = has_outline
	add_child(character)
	_characters.append(character)
	_triangles += character.triangle_count


func _add_model(data: CharacterData, has_outline: bool) -> void:
	var look: CharacterLook = CharacterLook.new()
	add_child(look)
	look.start(data)
	_characters.append(look)
	for instance: MeshInstance3D in look.meshes():
		if not has_outline:
			instance.material_override = instance.material_override.duplicate()
			instance.material_override.next_pass = null
		for surface: int in instance.mesh.get_surface_count():
			var indices: int = (instance.mesh as ArrayMesh).surface_get_array_index_len(surface)
			_triangles += roundi(indices / 3.0)


## Of the chef, as in the last minutes of a match, when there is the most.
func _add_steam(character: Node3D) -> void:
	var steam: HungerSteam = HungerSteam.new()
	character.add_child(steam)
	steam.position.y = STEAM_HEIGHT
	steam.show_phase(HungerRules.PHASES.size() - 1)


## The same route every time.
func _move() -> void:
	var travelled: float = _elapsed * SPEED
	for index: int in _characters.size():
		var place: Vector3 = _place_at(travelled + NEAREST + GAP * index)
		var ahead: Vector3 = _place_at(travelled + NEAREST + GAP * index + 0.5)
		var side: Vector3 = (ahead - place).cross(Vector3.UP).normalized()
		_characters[index].look_at_from_position(
			place + side * SPREAD * (index % 3 - 1),
			ahead + side * SPREAD * (index % 3 - 1),
			Vector3.UP,
			_characters[index] is PerfCharacter
		)
	_camera.position = _place_at(travelled) + Vector3.UP * EYES
	_camera.look_at(_place_at(travelled + NEAREST + GAP * 2.0) + Vector3.UP * 0.6)


func _place_at(travelled: float) -> Vector3:
	return _route.sample_baked(fmod(travelled, _route.get_baked_length()))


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
