class_name VoiceFilter
extends RefCounted
## Makes the voice of a bus resemble another one (TECH_SPEC §8.1): it moves its pitch, and makes its low,
## middle and high parts louder or quieter. It only comes near: the accent and the way of talking
## stay.

const DATA: VoiceFilterData = preload("res://data/voice/voice_filter.tres")
const SEMITONES: float = 12.0
## The band of VoiceProfile of each one of AudioEffectEQ6: 32, 100, 320, 1000, 3200 and 10000 Hz.
const BANDS: PackedInt32Array = [0, 0, 0, 1, 2, 2]

var _bus: StringName
var _pitch: AudioEffectPitchShift = AudioEffectPitchShift.new()
var _tone: AudioEffectEQ6 = AudioEffectEQ6.new()


## It is taken out with `remove`, or it goes away with the bus. `data` can be another one to try it.
func _init(
	bus: StringName, own: VoiceProfile, other: VoiceProfile, data: VoiceFilterData = DATA
) -> void:
	_bus = bus
	_pitch.pitch_scale = pow(2.0, semitones_between(own, other, data) / SEMITONES)
	var gains: PackedFloat64Array = gains_between(own, other, data)
	for band: int in BANDS.size():
		_tone.set_band_gain_db(band, gains[BANDS[band]])
	var index: int = AudioServer.get_bus_index(bus)
	if index >= 0 and data.strength > 0.0:
		AudioServer.add_bus_effect(index, _pitch)
		AudioServer.add_bus_effect(index, _tone)


static func semitones_between(
	own: VoiceProfile, other: VoiceProfile, data: VoiceFilterData = DATA
) -> float:
	var wanted: float = data.unknown_semitones
	if own.is_known() and other.is_known():
		wanted = SEMITONES * log(other.pitch() / own.pitch()) / log(2.0)
	return clampf(wanted, -data.max_semitones, data.max_semitones) * data.strength


## Decibels for each band of VoiceProfile.
static func gains_between(
	own: VoiceProfile, other: VoiceProfile, data: VoiceFilterData = DATA
) -> PackedFloat64Array:
	var gains: PackedFloat64Array = [0.0, 0.0, 0.0]
	if own.is_known() and other.is_known():
		for band: int in gains.size():
			var wanted: float = other.bands()[band] - own.bands()[band]
			gains[band] = clampf(wanted, -data.max_gain_db, data.max_gain_db) * data.strength
	return gains


func remove() -> void:
	var index: int = AudioServer.get_bus_index(_bus)
	if index < 0:
		return
	for effect: int in range(AudioServer.get_bus_effect_count(index) - 1, -1, -1):
		if AudioServer.get_bus_effect(index, effect) in [_pitch, _tone]:
			AudioServer.remove_bus_effect(index, effect)
