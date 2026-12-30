class_name PlacedSound
extends Node3D
## A sound that comes from a place (TECH_SPEC §8.2). It goes down from the start, and a wall
## muffles it and makes it reach less. Add it to whoever makes it.

const BUS: StringName = &"SFX"
## The filter of the engine for far sounds is off with this frequency.
const NO_FILTER_HZ: float = 20500.0
## Metres from the feet to the highest eyes, the ones of the chef. The radii are along the floor,
## and this difference of height is only that of a body.
const BODY_HEIGHT: float = 2.0
## Metres. Who is deaf still hears what is nearer, or what started there: its own body.
const OWN_REACH: float = 0.6

## Metres that it reaches in sight, and behind a wall.
var radius: float = 0.0
var wall_radius: float = 0.0

## Decibels over what the distance leaves.
var gain_db: float = 0.0
## 1 is the one of the sound itself.
var pitch: float = 1.0
## For the ones that sound again and again: its filter stays.
var is_frequent: bool = false
## It goes away when it ends.
var is_for_once: bool = false

## Of who listens here: it can walk away while it sounds.
var _is_own: bool = false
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


## For what happens once. It belongs to `parent`, and it stays in that place. Null, and nothing
## happens, if there is no sound for it.
static func play_at(
	parent: Node, place: Vector3, stream: AudioStream, metres: float, gain: float = 0.0
) -> PlacedSound:
	if stream == null:
		return null
	var sound: PlacedSound = PlacedSound.new()
	sound.is_for_once = true
	sound.top_level = true
	sound.gain_db = gain
	parent.add_child(sound)
	sound.global_position = place
	sound.play(stream, metres)
	return sound


## Who listens can come closer, or go behind a wall, while it sounds.
func _process(delta: float) -> void:
	var listener: Camera3D = get_viewport().get_camera_3d()
	if listener == null:
		_player.volume_db = Attenuation.SILENCE_DB
		return
	_occlusion.advance(delta, get_world_3d(), global_position, listener.global_position)
	_bus.set_cutoff(_occlusion.cutoff_hz())
	_player.volume_db = volume_from(listener.global_position) + gain_db


## `behind` are the metres behind a wall. Without them, the ones of every sound. Without a sound,
## it stays silent.
func play(stream: AudioStream, metres: float, behind: float = -1.0) -> void:
	if stream == null:
		return
	radius = metres
	wall_radius = behind if behind >= 0.0 else metres * GameConfig.balance.sfx_wall_radius_factor
	_occlusion = Occlusion.new()
	if _bus == null:
		_bus = MuffledBus.new(BUS)
		_player.bus = _bus.name
	_player.stream = stream
	_player.pitch_scale = pitch
	var listener: Camera3D = get_viewport().get_camera_3d()
	if is_for_once and listener != null:
		_is_own = _distance_to(listener.global_position) <= OWN_REACH
	_process(0.0)
	_player.play()
	set_process(true)


func stop() -> void:
	set_process(false)
	_player.stop()
	if not is_frequent:
		_player.bus = BUS
		_bus = null
	if is_for_once:
		queue_free()


func current() -> AudioStream:
	return _player.stream


func is_sounding() -> bool:
	return _player.playing


## For who hears it from there, with the walls of now.
func volume_from(ear: Vector3) -> float:
	var distance: float = _distance_to(ear)
	if AudioManager.is_deaf and not _is_own and distance > OWN_REACH:
		return Attenuation.SILENCE_DB
	return _occlusion.volume_db(
		Attenuation.volume_db(distance, 0.0, radius),
		Attenuation.volume_db(distance, 0.0, wall_radius)
	)


## Along the floor, and what is left of the height.
func _distance_to(ear: Vector3) -> float:
	var way: Vector3 = ear - global_position
	way.y = maxf(absf(way.y) - BODY_HEIGHT, 0.0)
	return way.length()
