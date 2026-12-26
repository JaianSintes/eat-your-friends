class_name TestAudioManager
extends GdUnitTestSuite
## The music by layers and the sounds without a place (GDD §11.1).

const HALF_FADE: float = AudioManager.FADE_TIME * 0.5


## The engine needs a moment to let go of a sound, and these can be the last tests.
func after() -> void:
	AudioManager.stop_sounds()
	await get_tree().create_timer(0.1).timeout


func after_test() -> void:
	(load(SoundLibrary.PATH) as SoundLibrary).streams.erase(SoundLibrary.UI_ERROR)
	AudioManager.stop_music()
	AudioManager.stop_sounds()


func test_the_layers_go_together() -> void:
	var library: SoundLibrary = load(SoundLibrary.PATH)
	var song: AudioStreamOggVorbis = library.music
	assert_bool(song.loop).is_true()
	var layers: AudioStreamSynchronized = MusicSketch.create(song)
	assert_int(layers.stream_count).is_equal(AudioManager.Layer.size())
	assert_object(layers.get_sync_stream(AudioManager.Layer.BASE)).is_same(song)
	for index: int in [AudioManager.Layer.TENSION, AudioManager.Layer.HUNGER]:
		var layer: AudioStreamWAV = layers.get_sync_stream(index)
		# After the whole song they are still together.
		var times: float = float(MusicSketch.SONG_BEATS) / MusicSketch.LOOP_BEATS
		assert_float(times).is_equal(roundf(times))
		assert_float(layer.get_length() * times).is_equal_approx(song.get_length(), 0.005)
		assert_int(layer.loop_mode).is_equal(AudioStreamWAV.LOOP_FORWARD)


func test_the_base_always_sounds_and_the_others_come_in_little_by_little() -> void:
	AudioManager.start_music()
	assert_bool(AudioManager.is_music_on()).is_true()
	assert_array(_heard()).is_equal([1.0, 0.0, 0.0])
	AudioManager.tension = 1.0
	AudioManager._process(HALF_FADE)
	assert_array(_heard()).is_equal([1.0, 0.5, 0.0])
	AudioManager.tension = 0.25
	AudioManager.hunger = 1.0
	AudioManager._process(AudioManager.FADE_TIME)
	assert_array(_heard()).is_equal([1.0, 0.25, 1.0])
	# The next match starts from nothing.
	AudioManager.start_music()
	AudioManager._process(HALF_FADE)
	assert_array(_heard()).is_equal([1.0, 0.0, 0.0])
	AudioManager.stop_music()
	assert_bool(AudioManager.is_music_on()).is_false()


func test_a_sound_goes_away_when_it_ends() -> void:
	AudioManager.play(Tone.create([440.0], 0.05))
	AudioManager.play(Tone.create([440.0], 0.05, true), 0.1)
	assert_array(AudioManager.playing()).has_size(2)
	await get_tree().create_timer(0.5).timeout
	assert_array(AudioManager.playing()).is_empty()


func test_who_asks_for_a_sound_can_stop_it() -> void:
	var sound: AudioStreamPlayer = AudioManager.play(Tone.create([440.0], 0.05, true), 0.1)
	sound.free()
	await get_tree().create_timer(0.2).timeout
	assert_array(AudioManager.playing()).is_empty()


func test_without_a_sound_nothing_happens() -> void:
	assert_object(AudioManager.play(null, 1.0)).is_null()
	assert_array(AudioManager.playing()).is_empty()


func _heard() -> Array[float]:
	var found: Array[float] = []
	for layer: AudioManager.Layer in AudioManager.Layer.values():
		found.append(AudioManager.heard(layer))
	return found


## The day that it has a sound: for now it is silent (B4-D43).
func test_an_error_sounds() -> void:
	EventBus.error_reported.emit(&"UI_REASON_FULL")
	assert_array(AudioManager.playing()).is_empty()
	var library: SoundLibrary = load(SoundLibrary.PATH)
	library.streams[SoundLibrary.UI_ERROR] = library.find(SoundLibrary.UI_CANCEL)
	EventBus.error_reported.emit(&"UI_REASON_FULL")
	assert_array(AudioManager.playing()).has_size(1)
	assert_object(AudioManager.playing()[0].stream).is_same(library.find(SoundLibrary.UI_ERROR))


## Without anybody having to remember it.
func test_the_buttons_sound() -> void:
	AudioManager.stop_sounds()
	var library: SoundLibrary = load(SoundLibrary.PATH)
	var button: Button = auto_free(Button.new())
	var back: Button = auto_free(Button.new())
	back.add_to_group(AudioManager.CANCEL_BUTTONS)
	add_child(button)
	add_child(back)
	button.mouse_entered.emit()
	button.pressed.emit()
	back.pressed.emit()
	button.disabled = true
	button.mouse_entered.emit()
	var heard: Array[AudioStream] = []
	for player: AudioStreamPlayer in AudioManager.playing():
		heard.append(player.stream)
		assert_str(player.bus).is_equal(AudioManager.INTERFACE)
	(
		assert_array(heard)
		. is_equal(
			[
				library.find(SoundLibrary.UI_HOVER),
				library.find(SoundLibrary.UI_ACCEPT),
				library.find(SoundLibrary.UI_CANCEL),
			]
		)
	)
	AudioManager.stop_sounds()
