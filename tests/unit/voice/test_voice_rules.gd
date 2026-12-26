class_name TestVoiceRules
extends GdUnitTestSuite
## When the voice is sent, who hears it and how loud.

const CLEAR: float = 5.0
const FAR: float = 15.0
const THRESHOLD: float = -45.0
const STEP: float = VoiceCapture.READ_INTERVAL


## A microphone in which the test decides what sounds. Each packet is its own sound.
class FakeMicrophone:
	extends VoiceDevice
	var amplitude: int = 0
	var is_on: bool = false
	var starts: int = 0
	## Packets that are left to read after stopping.
	var tail: int = 0

	func has_microphone() -> bool:
		return true

	func start() -> void:
		is_on = true
		starts += 1

	func stop() -> void:
		is_on = false
		tail = 1

	func read(_elapsed: float) -> PackedByteArray:
		var packet: PackedByteArray = []
		if is_on or tail > 0:
			tail = maxi(tail - 1, 0)
			packet.resize(2)
			packet.encode_s16(0, amplitude)
		return packet

	func decode(packet: PackedByteArray) -> PackedByteArray:
		return packet


func test_each_voice_has_its_own_volume() -> void:
	var volumes: PlayerVolumes = PlayerVolumes.new()
	assert_float(volumes.gain_db(7)).is_equal(0.0)
	volumes.set_volume(7, 0.5)
	assert_float(volumes.gain_db(7)).is_equal_approx(-6.02, 0.01)
	assert_float(volumes.gain_db(9)).is_equal(0.0)
	volumes.set_volume(7, 0.0)
	assert_float(volumes.gain_db(7)).is_equal(Attenuation.SILENCE_DB)
	volumes.set_volume(7, 3.0)
	volumes.silence(7, true)
	assert_float(volumes.gain_db(7)).is_equal(Attenuation.SILENCE_DB)
	volumes.silence(7, false)
	assert_float(volumes.gain_db(7)).is_equal(0.0)


## In both modes, and what was said before it is not sent later.
func test_a_silenced_microphone_sends_nothing() -> void:
	for is_push_to_talk: bool in [false, true]:
		var microphone: FakeMicrophone = FakeMicrophone.new()
		microphone.amplitude = 20000
		var capture: VoiceCapture = VoiceCapture.new(microphone, THRESHOLD)
		assert_array(capture.advance(STEP, is_push_to_talk, true)).is_not_empty()
		for step: int in 3:
			assert_array(capture.advance(STEP, is_push_to_talk, true, true)).is_empty()
			assert_bool(capture.is_speaking).is_false()
			assert_bool(microphone.is_on).is_false()
		assert_int(microphone.tail).is_equal(0)
		assert_array(capture.advance(STEP, is_push_to_talk, true)).is_not_empty()


func test_the_volume_goes_down_in_a_straight_line() -> void:
	assert_float(Attenuation.volume_db(0.0, CLEAR, FAR)).is_equal(0.0)
	assert_float(Attenuation.volume_db(5.0, CLEAR, FAR)).is_equal(0.0)
	assert_float(Attenuation.volume_db(10.0, CLEAR, FAR)).is_equal_approx(-15.0, 0.001)
	assert_float(Attenuation.volume_db(14.99, CLEAR, FAR)).is_equal_approx(-30.0, 0.1)
	assert_float(Attenuation.volume_db(15.0, CLEAR, FAR)).is_equal(Attenuation.SILENCE_DB)


func test_a_sound_without_a_clear_radius_goes_down_from_the_start() -> void:
	assert_float(Attenuation.volume_db(3.0, 0.0, 6.0)).is_equal_approx(-15.0, 0.001)


func test_only_who_is_near_hears_a_player() -> void:
	var places: Dictionary[int, Vector3] = {
		1: Vector3.ZERO, 2: Vector3.RIGHT * 14.9, 3: Vector3.RIGHT * 15.0, 4: Vector3.LEFT
	}
	assert_array(VoiceLink.find_listeners(1, [1, 2, 3, 4], places, FAR)).is_equal(
		PackedInt32Array([2, 4])
	)


func test_who_has_no_place_neither_speaks_nor_hears() -> void:
	var places: Dictionary[int, Vector3] = {1: Vector3.ZERO}
	assert_array(VoiceLink.find_listeners(1, [1, 2], places, FAR)).is_empty()
	assert_array(VoiceLink.find_listeners(2, [1, 2], places, FAR)).is_empty()


func test_in_the_lobby_everybody_hears_everybody() -> void:
	assert_array(VoiceLink.find_listeners(2, [1, 2, 3], null, FAR)).is_equal(
		PackedInt32Array([1, 3])
	)


## 1 and 2 are near, and 3 is far. 4, 5 and 6 are out of the match.
func test_who_is_out_hears_what_the_followed_one_hears_and_only_they_hear_it() -> void:
	const EVERYBODY: PackedInt32Array = [1, 2, 3, 4, 5, 6]
	var places: Dictionary[int, Vector3] = {
		1: Vector3.ZERO, 2: Vector3.RIGHT * 5.0, 3: Vector3.RIGHT * 50.0
	}
	var following: Dictionary[int, int] = {4: 1, 5: 3, 6: 0}
	var expected: Dictionary[int, PackedInt32Array] = {
		1: PackedInt32Array([2, 4]),
		2: PackedInt32Array([1, 4]),
		3: PackedInt32Array([5]),
		4: PackedInt32Array([5, 6]),
		5: PackedInt32Array([4, 6]),
	}
	for speaker: int in expected:
		assert_array(VoiceLink.find_listeners(speaker, EVERYBODY, places, FAR, following)).is_equal(
			expected[speaker]
		)


func test_who_is_not_a_player_is_not_heard() -> void:
	assert_array(VoiceLink.find_listeners(9, [1, 2], null, FAR)).is_empty()


## The settings show how loud the microphone is, and nobody hears it.
func test_testing_the_microphone_sends_nothing() -> void:
	var microphone: FakeMicrophone = FakeMicrophone.new()
	var capture: VoiceCapture = VoiceCapture.new(microphone, THRESHOLD)
	microphone.amplitude = 20000
	capture.is_tested = true
	assert_int(_count_sent(capture, 1.0, true, false)).is_equal(0)
	assert_float(capture.take_level()).is_greater(THRESHOLD)
	assert_float(capture.take_level()).is_equal(-INF)
	capture.is_tested = false
	assert_int(_count_sent(capture, 1.0, true, false)).is_equal(0)
	assert_bool(microphone.is_on).is_false()


func test_the_open_microphone_only_sends_what_is_over_the_threshold() -> void:
	var microphone: FakeMicrophone = FakeMicrophone.new()
	var capture: VoiceCapture = VoiceCapture.new(microphone, THRESHOLD)
	microphone.amplitude = 60
	assert_int(_count_sent(capture, 1.0, false, false)).is_equal(0)
	assert_bool(microphone.is_on).is_true()
	microphone.amplitude = 6000
	assert_int(_count_sent(capture, 1.0, false, false)).is_equal(roundi(1.0 / STEP))


func test_the_open_microphone_does_not_cut_the_end_of_a_word() -> void:
	var microphone: FakeMicrophone = FakeMicrophone.new()
	var capture: VoiceCapture = VoiceCapture.new(microphone, THRESHOLD)
	microphone.amplitude = 6000
	_count_sent(capture, STEP, false, false)
	microphone.amplitude = 0
	var sent: int = _count_sent(capture, 2.0, false, false)
	assert_float(sent * STEP).is_equal_approx(VoiceCapture.HOLD, STEP * 1.5)
	assert_bool(capture.is_speaking).is_false()


func test_with_push_to_talk_the_microphone_is_closed_until_the_key() -> void:
	var microphone: FakeMicrophone = FakeMicrophone.new()
	var capture: VoiceCapture = VoiceCapture.new(microphone, THRESHOLD)
	assert_int(_count_sent(capture, 1.0, true, false)).is_equal(0)
	assert_int(microphone.starts).is_equal(0)
	# With the key held the threshold does not count.
	assert_int(_count_sent(capture, 0.5, true, true)).is_equal(roundi(0.5 / STEP))
	assert_int(_count_sent(capture, 1.0, true, false)).is_equal(1)
	assert_bool(microphone.is_on).is_false()


func test_closing_the_open_microphone_does_not_send_what_was_left() -> void:
	var microphone: FakeMicrophone = FakeMicrophone.new()
	var capture: VoiceCapture = VoiceCapture.new(microphone, THRESHOLD)
	microphone.amplitude = 60
	_count_sent(capture, 0.5, false, false)
	assert_int(_count_sent(capture, 0.5, true, false)).is_equal(0)


func test_the_test_tone_only_sounds_with_the_key() -> void:
	var capture: VoiceCapture = VoiceCapture.new(ToneVoice.new(3), THRESHOLD)
	assert_int(_count_sent(capture, 1.0, false, false)).is_equal(0)
	assert_int(_count_sent(capture, 1.0, false, true)).is_greater(0)


func test_the_test_tone_is_continuous() -> void:
	var tone: ToneVoice = ToneVoice.new(3)
	tone.start()
	var sound: PackedByteArray = tone.decode(tone.read(0.05))
	var first: int = sound.size() >> 1
	sound.append_array(tone.decode(tone.read(0.05)))
	assert_int(first).is_equal(roundi(0.05 * VoiceDevice.SAMPLE_RATE))
	# Between two packets, no bigger jump than inside one.
	var largest: int = 0
	for index: int in range(1, first):
		largest = maxi(largest, absi(sound.decode_s16(index * 2) - sound.decode_s16(index * 2 - 2)))
	var jump: int = absi(sound.decode_s16(first * 2) - sound.decode_s16(first * 2 - 2))
	assert_int(jump).is_less_equal(largest + 1)


func test_a_wrong_packet_makes_no_sound() -> void:
	var tone: ToneVoice = ToneVoice.new(3)
	assert_array(tone.decode([1, 2, 3])).is_empty()
	assert_array(tone.decode([255, 255, 255, 255, 0, 0, 0, 0])).is_empty()


func test_the_answers_of_steam_are_cut_to_their_size() -> void:
	var service: GDScript = load("res://autoloads/steam_service.gd")
	var buffer: PackedByteArray = [1, 2, 3, 4]
	for field: String in ["written", "size"]:
		var response: Dictionary = {"result": Steam.VOICE_RESULT_OK, field: 2, "buffer": buffer}
		assert_array(service.call("extract_voice", response, "buffer")).is_equal(
			PackedByteArray([1, 2])
		)
	var failure: Dictionary = {
		"result": Steam.VOICE_RESULT_NOT_RECORDING, "written": 2, "buffer": buffer
	}
	assert_array(service.call("extract_voice", failure, "buffer")).is_empty()
	assert_array(service.call("extract_voice", {}, "buffer")).is_empty()


## Packets sent during that time, at the pace in which they are read.
func _count_sent(capture: VoiceCapture, seconds: float, is_push: bool, is_held: bool) -> int:
	var sent: int = 0
	for _index: int in roundi(seconds / STEP):
		if not capture.advance(STEP, is_push, is_held).is_empty():
			sent += 1
	return sent
