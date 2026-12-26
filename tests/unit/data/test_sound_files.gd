class_name TestSoundFiles
extends GdUnitTestSuite
## The format of the chosen sounds (CODING_GUIDELINES §10.4). The engine compresses them when it
## imports them, so the file is what is read.

## Bytes from the start of a WAV file.
const CHANNELS: int = 22
const RATE: int = 24
const BITS: int = 34


func test_the_effects_have_the_format_of_the_project() -> void:
	var library: SoundLibrary = load(SoundLibrary.PATH)
	assert_int(library.streams.size()).is_greater(20)
	for id: StringName in library.streams:
		var path: String = library.streams[id].resource_path
		assert_str(path).ends_with(".wav")
		var file: FileAccess = FileAccess.open(path, FileAccess.READ)
		var header: PackedByteArray = file.get_buffer(BITS + 2)
		var found: Array[int] = [
			header.decode_u16(CHANNELS), header.decode_u32(RATE), header.decode_u16(BITS)
		]
		# In mono: almost all of them come from a place.
		assert_array(found).override_failure_message("%s: %s" % [id, found]).is_equal(
			[1, 48000, 16]
		)


func test_the_music_is_an_ogg() -> void:
	var library: SoundLibrary = load(SoundLibrary.PATH)
	assert_object(library.music).is_instanceof(AudioStreamOggVorbis)
