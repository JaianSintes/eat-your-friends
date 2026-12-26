class_name Tone
extends RefCounted
## Provisional sounds, until the ones of M6: some notes, one after another, made by code.

const MIX_RATE: int = 22050
const LOUDNESS: float = 0.25


## `notes` are in hertz, and `seconds` is what each one lasts. `fall` is how fast they fade.
static func create(
	notes: Array[float], seconds: float, is_loop: bool = false, fall: float = 0.0
) -> AudioStreamWAV:
	var samples: int = int(seconds * MIX_RATE)
	var data: PackedByteArray = []
	data.resize(samples * notes.size() * 2)
	for note: int in notes.size():
		for index: int in samples:
			var wave: float = sin(TAU * notes[note] * index / MIX_RATE) * LOUDNESS
			wave *= exp(-fall * index / MIX_RATE)
			data.encode_s16((note * samples + index) * 2, int(wave * 32767.0))
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.data = data
	if is_loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = samples * notes.size()
	return stream
