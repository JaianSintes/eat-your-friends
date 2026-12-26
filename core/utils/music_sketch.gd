class_name MusicSketch
extends RefCounted
## Provisional music until the author chooses the real one: three layers with the same length,
## made by code. In the order of `AudioManager.Layer`.

const MIX_RATE: int = 11025
## Seconds of a step, and how many the loop has.
const STEP: float = 0.2
const STEPS: int = 32
const LOUDNESS: float = 0.5
## In hertz, one for each step. 0 is a silence.
const BASE: Array[float] = [
	262.0, 0.0, 330.0, 0.0, 392.0, 0.0, 330.0, 0.0, 294.0, 0.0, 349.0, 0.0, 440.0, 0.0, 349.0, 0.0
]
const TENSION: Array[float] = [98.0, 98.0, 0.0, 98.0, 98.0, 0.0, 104.0, 0.0]
const HUNGER: Array[float] = [65.0, 0.0, 0.0, 65.0, 0.0, 0.0, 78.0, 0.0]


static func create() -> AudioStreamSynchronized:
	var layers: AudioStreamSynchronized = AudioStreamSynchronized.new()
	layers.stream_count = 3
	layers.set_sync_stream(0, _pluck(BASE, 9.0))
	layers.set_sync_stream(1, _pluck(TENSION, 16.0))
	layers.set_sync_stream(2, _pluck(HUNGER, 5.0))
	return layers


## Notes that start strong and fade. `fall` is how fast.
static func _pluck(notes: Array[float], fall: float) -> AudioStreamWAV:
	var samples: int = int(STEP * MIX_RATE)
	var data: PackedByteArray = []
	data.resize(samples * STEPS * 2)
	for step: int in STEPS:
		var note: float = notes[step % notes.size()]
		if note <= 0.0:
			continue
		for index: int in samples:
			var time: float = float(index) / MIX_RATE
			# It ends in silence, and it does not click.
			var strength: float = exp(-fall * time) * minf((samples - index) / 200.0, 1.0)
			var wave: float = sin(TAU * note * time) * strength * LOUDNESS
			data.encode_s16((step * samples + index) * 2, int(wave * 32767.0))
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = samples * STEPS
	return stream
