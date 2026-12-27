class_name TestMicrophoneIcon
extends GdUnitTestSuite


func after_test() -> void:
	GameConfig.settings.is_push_to_talk = false


func test_it_says_when_the_player_is_heard() -> void:
	var voice: VoiceChat = auto_free(VoiceChat.new())
	add_child(voice)
	var icon: MicrophoneIcon = auto_free(MicrophoneIcon.new())
	icon.watch(voice)
	add_child(icon)
	var capture: VoiceCapture = voice.get("_capture")
	capture.is_speaking = true
	icon._process(0.0)
	assert_int(icon.look).is_equal(MicrophoneIcon.Look.SPEAKING)


## TECH_SPEC §8.1: with push to talk the microphone is closed until the key is held.
func test_it_is_dim_while_it_waits_for_the_key() -> void:
	var voice: VoiceChat = auto_free(VoiceChat.new())
	add_child(voice)
	var icon: MicrophoneIcon = auto_free(MicrophoneIcon.new())
	icon.watch(voice)
	add_child(icon)
	icon._process(0.0)
	assert_int(icon.look).is_equal(MicrophoneIcon.Look.OPEN)
	GameConfig.settings.is_push_to_talk = true
	icon._process(0.0)
	assert_int(icon.look).is_equal(MicrophoneIcon.Look.CLOSED)


## Its shapes overlap: translucent, they would look like a stain.
func test_its_colours_are_in_the_theme_and_hide_what_is_behind() -> void:
	var icon: MicrophoneIcon = auto_free(MicrophoneIcon.new())
	add_child(icon)
	for id: StringName in MicrophoneIcon.COLORS.values() + [&"edge"]:
		assert_bool(icon.has_theme_color(id, MicrophoneIcon.TYPE)).is_true()
		assert_float(icon.get_theme_color(id, MicrophoneIcon.TYPE).a).is_equal(1.0)
