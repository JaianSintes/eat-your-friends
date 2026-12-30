class_name VoiceSpeaker
extends Node3D
## Plays the voice of one player: from its place in the match, or without a place in the lobby.

const BUS: StringName = &"Voice"
## Silence before the first packet: it leaves time for the ones that come late.
const DELAY: float = 0.1
## More than this waiting to sound would be a voice too old: it is discarded.
const LONGEST_WAIT: float = 0.5
## Its own filter for far sounds is off with this frequency.
const NO_FILTER_HZ: float = 20500.0

## What the local player has chosen for this voice.
var gain_db: float = 0.0

var _playback: AudioStreamGeneratorPlayback
var _capacity: int = 0
var _placed: AudioStreamPlayer3D
var _flat: AudioStreamPlayer
## The radii of the match, or null: then it sounds the same everywhere.
var _balance: BalanceConfig
var _occlusion: Occlusion = Occlusion.new()
var _bus: MuffledBus
## Null while it sounds as itself.
var _filter: VoiceFilter


static func create(balance: BalanceConfig = null) -> VoiceSpeaker:
	var speaker: VoiceSpeaker = VoiceSpeaker.new()
	speaker._balance = balance
	return speaker


func _ready() -> void:
	var stream: AudioStreamGenerator = AudioStreamGenerator.new()
	stream.mix_rate = VoiceDevice.SAMPLE_RATE
	stream.buffer_length = LONGEST_WAIT
	if _balance != null:
		_bus = MuffledBus.new(BUS)
		_placed = AudioStreamPlayer3D.new()
		_placed.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		_placed.attenuation_filter_cutoff_hz = NO_FILTER_HZ
		_placed.volume_db = Attenuation.SILENCE_DB
		_placed.stream = stream
		_placed.bus = _bus.name
		add_child(_placed)
		_placed.play()
		_playback = _placed.get_stream_playback()
	else:
		_flat = AudioStreamPlayer.new()
		_flat.stream = stream
		_flat.bus = BUS
		add_child(_flat)
		_flat.play()
		_playback = _flat.get_stream_playback()
	_capacity = _playback.get_frames_available()


func _process(delta: float) -> void:
	if _placed == null:
		_flat.volume_db = gain_db
		return
	var listener: Camera3D = get_viewport().get_camera_3d()
	if listener != null:
		_occlusion.advance(delta, get_world_3d(), global_position, listener.global_position)
		_bus.set_cutoff(_occlusion.cutoff_hz())
		_placed.volume_db = volume_from(listener.global_position) + gain_db


func volume_from(place: Vector3) -> float:
	if AudioManager.is_deaf:
		return Attenuation.SILENCE_DB
	var distance: float = global_position.distance_to(place)
	return _occlusion.volume_db(
		Attenuation.volume_db(distance, _balance.voice_clear_radius, _balance.voice_max_radius),
		Attenuation.volume_db(
			distance, _balance.voice_wall_clear_radius, _balance.voice_wall_max_radius
		)
	)


## From now on it resembles another voice. Only for the ones with a place.
func imitate(own: VoiceProfile, other: VoiceProfile, data: VoiceFilterData) -> void:
	be_itself()
	if _bus != null:
		_filter = VoiceFilter.new(_bus.name, own, other, data)


func be_itself() -> void:
	if _filter != null:
		_filter.remove()
		_filter = null


## The one that only this voice goes through, or the one of all the voices.
func bus_name() -> StringName:
	return BUS if _bus == null else _bus.name


## There is something left to sound.
func is_sounding() -> bool:
	return waiting() > 0.0


## Seconds of voice that have not sounded yet.
func waiting() -> float:
	return float(_capacity - _playback.get_frames_available()) / VoiceDevice.SAMPLE_RATE


## Samples of 16 bits, one channel.
func play(sound: PackedByteArray) -> void:
	var frames: PackedVector2Array = []
	if not is_sounding():
		frames.resize(roundi(DELAY * VoiceDevice.SAMPLE_RATE))
	var start: int = frames.size()
	var count: int = sound.size() >> 1
	frames.resize(start + count)
	for index: int in count:
		frames[start + index] = Vector2.ONE * (sound.decode_s16(index * 2) / 32768.0)
	# The engine makes its buffer longer than what it is asked for.
	var length: float = float(frames.size()) / VoiceDevice.SAMPLE_RATE
	if waiting() + length <= LONGEST_WAIT and _playback.can_push_buffer(frames.size()):
		_playback.push_buffer(frames)
