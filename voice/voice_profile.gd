class_name VoiceProfile
extends RefCounted
## What a voice is like: how high it is, and how loud its low, middle and high parts are. It
## learns while it listens, and stops when it has heard enough.

const BANDS: int = 3
## Hertz between the bands.
const LOW_HZ: float = 500.0
const HIGH_HZ: float = 2000.0
## A person who speaks is between these two.
const LOWEST_PITCH: float = 70.0
const HIGHEST_PITCH: float = 400.0
## The pitch does not need all the samples: one of each 6 is enough, and much faster.
const STRIDE: int = 6
const PITCH_RATE: float = float(VoiceDevice.SAMPLE_RATE) / STRIDE
## Of the ones above: 80 ms.
const WINDOW: int = 320
## Quieter than this is not a voice.
const QUIETEST: float = 0.0001
## From 0 to 1, how much a voice has to repeat itself to have a pitch. An "s" has none.
const CLEAREST: float = 0.6
## The first repetition that is almost as good as the best one: twice its length is also good.
const ALMOST: float = 0.9
## Windows with a pitch: at least to know it, and to stop listening.
const FEWEST: int = 5
const ENOUGH: int = 50

var _pitches: PackedFloat64Array = []
var _energies: PackedFloat64Array = [0.0, 0.0, 0.0]
var _window: PackedFloat64Array = []
var _window_energies: PackedFloat64Array = [0.0, 0.0, 0.0]
var _low: float = 0.0
var _middle: float = 0.0
var _sum: float = 0.0
var _summed: int = 0
var _low_blend: float = 1.0 - exp(-TAU * LOW_HZ / VoiceDevice.SAMPLE_RATE)
var _middle_blend: float = 1.0 - exp(-TAU * HIGH_HZ / VoiceDevice.SAMPLE_RATE)


## Samples of 16 bits, one channel, as VoiceDevice gives them.
func listen(sound: PackedByteArray) -> void:
	for index: int in sound.size() >> 1:
		if not is_learning():
			return
		_hear(sound.decode_s16(index * 2) / 32768.0)


## It has not heard enough yet.
func is_learning() -> bool:
	return _pitches.size() < ENOUGH


func is_known() -> bool:
	return _pitches.size() >= FEWEST


## Hertz, or 0 if it is not known.
func pitch() -> float:
	if not is_known():
		return 0.0
	var sorted: PackedFloat64Array = _pitches.duplicate()
	sorted.sort()
	return sorted[sorted.size() >> 1]


## Decibels of each band, compared with the whole voice.
func bands() -> PackedFloat64Array:
	var total: float = _energies[0] + _energies[1] + _energies[2]
	var found: PackedFloat64Array = []
	for energy: float in _energies:
		found.append(0.0 if total <= 0.0 else 10.0 * log(maxf(energy / total, 1e-6)) / log(10.0))
	return found


func _hear(sample: float) -> void:
	_low += (sample - _low) * _low_blend
	_middle += (sample - _middle) * _middle_blend
	_window_energies[0] += _low * _low
	_window_energies[1] += (_middle - _low) * (_middle - _low)
	_window_energies[2] += (sample - _middle) * (sample - _middle)
	_sum += sample
	_summed += 1
	if _summed < STRIDE:
		return
	_window.append(_sum / STRIDE)
	_sum = 0.0
	_summed = 0
	if _window.size() == WINDOW:
		_finish_window()


func _finish_window() -> void:
	var found: float = _find_pitch()
	if found > 0.0:
		_pitches.append(found)
		for band: int in BANDS:
			_energies[band] += _window_energies[band]
	_window.clear()
	_window_energies.fill(0.0)


## The time after which the sound repeats itself. 0 if it does not.
func _find_pitch() -> float:
	var shortest: int = floori(PITCH_RATE / HIGHEST_PITCH)
	var longest: int = ceili(PITCH_RATE / LOWEST_PITCH)
	var count: int = WINDOW - longest - 1
	var energy: float = 0.0
	for index: int in count:
		energy += _window[index] * _window[index]
	if energy / count < QUIETEST:
		return 0.0
	var likeness: PackedFloat64Array = []
	var best: float = 0.0
	for lag: int in range(shortest - 1, longest + 2):
		likeness.append(_likeness(lag, count, energy))
		best = maxf(best, likeness[-1])
	if best < CLEAREST:
		return 0.0
	for index: int in range(1, likeness.size() - 1):
		var now: float = likeness[index]
		var before: float = likeness[index - 1]
		var after: float = likeness[index + 1]
		if now >= best * ALMOST and now >= before and now >= after:
			# Between two samples, where the top of the curve is.
			var bend: float = before - 2.0 * now + after
			var shift: float = 0.0 if is_zero_approx(bend) else 0.5 * (before - after) / bend
			return PITCH_RATE / (shortest - 1 + index + shift)
	return 0.0


func _likeness(lag: int, count: int, energy: float) -> float:
	var product: float = 0.0
	var later: float = 0.0
	for index: int in count:
		var other: float = _window[index + lag]
		product += _window[index] * other
		later += other * other
	return product / sqrt(maxf(energy * later, 1e-12))
