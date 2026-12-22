class_name ToneVoice
extends VoiceDevice
## Without Steam there is no voice: a different tone for each player takes its place, to check
## who hears whom and how loud (TECH_SPEC §8.1).

const PACKET_SIZE: int = 8
const LOWEST_FREQUENCY: int = 220
const STEP: int = 55
const TONES: int = 8
const AMPLITUDE: float = 0.2
## Longer packets are not valid: nobody asks for more than one second at once.
const MAX_SAMPLES: int = SAMPLE_RATE

var _frequency: int
var _is_on: bool = false
var _next_sample: int = 0


func _init(player_id: int) -> void:
	_frequency = LOWEST_FREQUENCY + STEP * (player_id % TONES)


func start() -> void:
	_is_on = true


func stop() -> void:
	_is_on = false


func read(elapsed: float) -> PackedByteArray:
	var packet: PackedByteArray = []
	if not _is_on:
		return packet
	var count: int = mini(roundi(elapsed * SAMPLE_RATE), MAX_SAMPLES)
	packet.resize(PACKET_SIZE)
	packet.encode_u16(0, _frequency)
	packet.encode_u16(2, count)
	packet.encode_u32(4, _next_sample)
	# A whole second later the wave is at the same point.
	_next_sample = (_next_sample + count) % SAMPLE_RATE
	return packet


func decode(packet: PackedByteArray) -> PackedByteArray:
	var sound: PackedByteArray = []
	if packet.size() != PACKET_SIZE or packet.decode_u16(2) > MAX_SAMPLES:
		return sound
	var count: int = packet.decode_u16(2)
	var first: int = packet.decode_u32(4)
	var pace: float = TAU * packet.decode_u16(0) / SAMPLE_RATE
	sound.resize(count * 2)
	for index: int in count:
		var value: float = sin(pace * (first + index)) * AMPLITUDE
		sound.encode_s16(index * 2, roundi(value * 32767.0))
	return sound
