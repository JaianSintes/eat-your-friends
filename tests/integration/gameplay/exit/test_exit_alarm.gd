class_name TestExitAlarm
extends GdUnitTestSuite
## The alarm of the exit (GDD §7.3), that everybody hears wherever they are. For now it is silent
## (B4-D37), so these tests lend it a sound.

const DOOR: PackedScene = preload("res://gameplay/exit/exit_door.tscn")

var _library: SoundLibrary = load(SoundLibrary.PATH)
var _door: ExitDoor


## The engine needs a moment to let go of a sound, and these can be the last tests.
func after() -> void:
	AudioManager.stop_sounds()
	await get_tree().create_timer(0.1).timeout


func before_test() -> void:
	AudioManager.stop_sounds()
	_door = auto_free(DOOR.instantiate())
	add_child(_door)
	_library.streams[SoundLibrary.EXIT_ALARM] = Tone.create([440.0], 0.1, true)


func after_test() -> void:
	_library.streams.erase(SoundLibrary.EXIT_ALARM)


func test_without_a_sound_it_opens_in_silence() -> void:
	_library.streams.erase(SoundLibrary.EXIT_ALARM)
	_door.open()
	assert_bool(_door.is_open).is_true()
	assert_array(AudioManager.playing()).is_empty()


func test_it_sounds_when_the_exit_opens() -> void:
	assert_array(AudioManager.playing()).is_empty()
	_door.open()
	assert_array(AudioManager.playing()).has_size(1)


## Who leaves in that moment does not hear it in the menu.
func test_out_of_the_match_there_is_none() -> void:
	_door.open()
	remove_child(_door)
	assert_array(AudioManager.playing()).is_empty()
	add_child(_door)
