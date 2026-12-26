class_name PlacedSound
extends Node3D
## A sound that comes from a place (TECH_SPEC §8.2). It goes down from the start, and a wall
## muffles it and makes it reach less. Add it to whoever makes it.

const BUS: StringName = &"SFX"
## The filter of the engine for far sounds is off with this frequency.
const NO_FILTER_HZ: float = 20500.0

## Metres that it reaches in sight, and behind a wall.
var radius: float = 0.0
var wall_radius: float = 0.0

var _player: AudioStreamPlayer3D
var _occlusion: Occlusion
## Only while it sounds: most of them are silent most of the time.
var _bus: MuffledBus


func _ready() -> void:
	set_process(false)
	_player = AudioStreamPlayer3D.new()
	_player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	_player.attenuation_filter_cutoff_hz = NO_FILTER_HZ
	_player.finished.connect(stop)
	add_child(_player)


## Who listens can come closer, or go behind a wall, while it sounds.
func _process(delta: float) -> void:
	var listener: Camera3D = get_viewport().get_camera_3d()
	if listener == null:
		_player.volume_db = Attenuation.SILENCE_DB
		return
	_occlusion.advance(delta, get_world_3d(), global_position, listener.global_position)
	_bus.set_cutoff(_occlusion.cutoff_hz())
	_player.volume_db = volume_from(listener.global_position)


## `behind` are the metres behind a wall. Without them, the ones of every sound.
func play(stream: AudioStream, metres: float, behind: float = -1.0) -> void:
	radius = metres
	wall_radius = behind if behind >= 0.0 else metres * GameConfig.balance.sfx_wall_radius_factor
	_occlusion = Occlusion.new()
	if _bus == null:
		_bus = MuffledBus.new(BUS)
		_player.bus = _bus.name
	_player.stream = stream
	_process(0.0)
	_player.play()
	set_process(true)


func stop() -> void:
	set_process(false)
	_player.stop()
	_player.bus = BUS
	_bus = null


func is_sounding() -> bool:
	return _player.playing


## For who hears it from there, with the walls of now.
func volume_from(ear: Vector3) -> float:
	var distance: float = global_position.distance_to(ear)
	return _occlusion.volume_db(
		Attenuation.volume_db(distance, 0.0, radius),
		Attenuation.volume_db(distance, 0.0, wall_radius)
	)
