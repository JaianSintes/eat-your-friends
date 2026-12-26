class_name TestMusicSketch
extends GdUnitTestSuite
## The layers of the music go with the song that the author chose (TECH_SPEC §8.4).

const LAYERS: int = 3
## Seconds that are listened to, from the start and until the end of the song.
const HEARD: float = 8.0
## Seconds: the song moves a bit against its own tempo, so no layer can fall just on all its beats.
const TOLERANCE: float = 0.025
## Pieces in which a beat is cut.
const PIECES: int = 100


## The strongest attacks of the song are at the start of each half a beat.
func test_the_layers_fall_on_the_beats_of_the_song() -> void:
	var library: SoundLibrary = load(SoundLibrary.PATH)
	var length: float = library.music.get_length()
	var beat: float = length / MusicSketch.SONG_BEATS
	var layers: AudioStreamSynchronized = MusicSketch.create(library.music)
	for from: float in [0.0, length - HEARD]:
		var song: float = _attack(library.music, beat * 0.5, from)
		for index: int in range(1, LAYERS):
			var late: float = _attack(layers.get_sync_stream(index), beat * 0.5, 0.0) - song
			late = wrapf(late, -beat * 0.25, beat * 0.25)
			(
				assert_float(absf(late))
				. override_failure_message(
					"layer %d is %.3f s late at second %d of the song" % [index, late, from]
				)
				. is_less(TOLERANCE)
			)


## Seconds from the start of each period until the moment when the sound grows the most.
func _attack(stream: AudioStream, period: float, from: float) -> float:
	var rate: float = AudioServer.get_mix_rate()
	var piece: float = period / PIECES
	var playback: AudioStreamPlayback = stream.instantiate_playback()
	playback.start(from)
	var frames: PackedVector2Array = playback.mix_audio(1.0, int(HEARD * rate))
	var first: int = int(from / piece)
	var energy: PackedFloat64Array = []
	energy.resize(int(HEARD / piece) + 2)
	for index: int in frames.size():
		energy[int((from + index / rate) / piece) - first] += frames[index].length_squared()
	var growth: PackedFloat64Array = []
	growth.resize(PIECES)
	for index: int in range(4, energy.size() - 2):
		var more: float = sqrt(energy[index]) - sqrt(energy[index - 4])
		growth[(first + index) % PIECES] += maxf(more, 0.0)
	var best: int = 0
	for index: int in PIECES:
		if growth[index] > growth[best]:
			best = index
	return best * piece
