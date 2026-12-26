class_name MusicSketch
extends RefCounted
## The music of the match in layers, in the order of `AudioManager.Layer`: the song that the
## author chose, and over it the tension and the hunger. These two are provisional, made by code
## with the tempo and the key of the song, and they repeat a whole number of times in it.

const MIX_RATE: int = 11025
## Beats of the whole song, and of the layers over it.
const SONG_BEATS: int = 376
const LOOP_BEATS: int = 8
## Half a beat each one.
const STEPS: int = LOOP_BEATS * 2
## Seconds of the song before its first beat. The song moves a bit against its own tempo: this is
## the middle, and no beat of it is farther than 0.015 s from the ones of the layers.
const FIRST_BEAT: float = 0.008
const LOUDNESS: float = 0.5
## In hertz, one for each step. 0 is a silence. The song is in C and goes from C to G and to F: a G
## and a C fit in almost all of it.
const TENSION: Array[float] = [98.0, 98.0, 0.0, 98.0, 98.0, 0.0, 130.8, 0.0]
const HUNGER: Array[float] = [49.0, 0.0, 0.0, 49.0, 0.0, 0.0, 65.4, 0.0]


static func create(song: AudioStream) -> AudioStreamSynchronized:
	var seconds: float = song.get_length() * LOOP_BEATS / SONG_BEATS
	var layers: AudioStreamSynchronized = AudioStreamSynchronized.new()
	layers.stream_count = 3
	layers.set_sync_stream(0, song)
	layers.set_sync_stream(1, _pluck(TENSION, 16.0, seconds))
	layers.set_sync_stream(2, _pluck(HUNGER, 5.0, seconds))
	return layers


## Notes that start strong and fade, for so many seconds. `fall` is how fast.
static func _pluck(notes: Array[float], fall: float, seconds: float) -> AudioStreamWAV:
	var total: int = roundi(seconds * MIX_RATE)
	var samples: int = floori(float(total) / STEPS)
	var data: PackedByteArray = []
	data.resize(total * 2)
	for step: int in STEPS:
		var note: float = notes[step % notes.size()]
		if note <= 0.0:
			continue
		var start: int = roundi((FIRST_BEAT + seconds * step / STEPS) * MIX_RATE)
		for index: int in samples:
			var time: float = float(index) / MIX_RATE
			# It ends in silence, and it does not click.
			var strength: float = exp(-fall * time) * minf((samples - index) / 200.0, 1.0)
			var wave: float = sin(TAU * note * time) * strength * LOUDNESS
			# What does not fit at the end goes at the start: it repeats.
			data.encode_s16((start + index) % total * 2, int(wave * 32767.0))
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = total
	return stream
