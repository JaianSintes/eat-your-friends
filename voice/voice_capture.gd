class_name VoiceCapture
extends RefCounted
## Decides when the voice of the local player is sent (GDD §9): with the microphone open, when
## it is louder than the threshold; with push to talk, while the key is held.

## Packets of 50 ms.
const READ_INTERVAL: float = 0.05
## It goes on sending for this time after the last loud sound, so that it does not cut words.
const HOLD: float = 0.4

var is_speaking: bool = false

var _device: VoiceDevice
var _threshold_db: float
var _is_recording: bool = false
var _since_read: float = 0.0
var _since_loud: float = INF
## What is left to read was said with the key held.
var _is_tail_wanted: bool = false


func _init(device: VoiceDevice, threshold_db: float) -> void:
	_device = device
	_threshold_db = threshold_db


## Returns the packet to send now, or empty. Silenced, it does not even record.
func advance(
	delta: float, is_push_to_talk: bool, is_key_held: bool, is_silenced: bool = false
) -> PackedByteArray:
	var is_open: bool = not is_push_to_talk and _device.has_microphone()
	_record((is_open or is_key_held) and not is_silenced)
	if _is_recording:
		_is_tail_wanted = not is_open
	_since_read += delta
	_since_loud += delta
	if _since_read < READ_INTERVAL:
		return PackedByteArray()
	var packet: PackedByteArray = _device.read(_since_read)
	_since_read = 0.0
	if is_silenced:
		# What was left to read is lost too.
		_since_loud = INF
		is_speaking = false
	elif is_open:
		if not packet.is_empty() and level_db(_device.decode(packet)) >= _threshold_db:
			_since_loud = 0.0
		is_speaking = _since_loud < HOLD
	else:
		is_speaking = _is_tail_wanted and not packet.is_empty()
	return packet if is_speaking else PackedByteArray()


func stop() -> void:
	_record(false)
	is_speaking = false


## Average loudness of samples of 16 bits. 0 is the highest possible.
static func level_db(sound: PackedByteArray) -> float:
	var count: int = sound.size() >> 1
	if count == 0:
		return -INF
	var total: float = 0.0
	for index: int in count:
		var value: float = sound.decode_s16(index * 2) / 32768.0
		total += value * value
	return linear_to_db(sqrt(total / count))


func _record(value: bool) -> void:
	if value == _is_recording:
		return
	_is_recording = value
	if value:
		_device.start()
	else:
		_device.stop()
