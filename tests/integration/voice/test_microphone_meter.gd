class_name TestMicrophoneMeter
extends GdUnitTestSuite
## The settings show how loud the microphone hears, also with the key to talk, and send nothing.

const SCREEN: PackedScene = preload("res://ui/settings/settings_screen.tscn")

var _chat: VoiceChat
var _device: Loud = Loud.new()


## A microphone with somebody shouting.
class Loud:
	extends VoiceDevice
	var is_on: bool = false

	func has_microphone() -> bool:
		return true

	func start() -> void:
		is_on = true

	func stop() -> void:
		is_on = false

	func read(_elapsed: float) -> PackedByteArray:
		var packet: PackedByteArray = []
		if is_on:
			packet.resize(2)
			packet.encode_s16(0, 20000)
		return packet

	func decode(packet: PackedByteArray) -> PackedByteArray:
		return packet


func before_test() -> void:
	NetSession.voice.volumes = PlayerVolumes.new()
	_chat = auto_free(VoiceChat.new())
	add_child(_chat)
	_chat.set("_capture", VoiceCapture.new(_device, GameConfig.settings.voice_threshold_db))


func after_test() -> void:
	GameConfig.start_settings("")


func test_the_level_is_seen_and_nothing_is_sent() -> void:
	GameConfig.change_setting(&"is_push_to_talk", true)
	var sent: int = NetSession.voice.get("_sent")
	var screen: SettingsScreen = auto_free(SCREEN.instantiate())
	add_child(screen)
	var meter: MicrophoneMeter = screen.find_child("Microphone", true, false)
	var bar: ProgressBar = meter.get_node("%Level")
	assert_float(bar.value).is_equal(bar.min_value)
	for frame: int in 10:
		meter._process(VoiceCapture.READ_INTERVAL)
		_chat._process(VoiceCapture.READ_INTERVAL)
	assert_bool(_device.is_on).is_true()
	assert_float(bar.value).is_equal(bar.max_value)
	assert_int(NetSession.voice.get("_sent")).is_equal(sent)
	# Nobody asks any more.
	_chat._process(VoiceCapture.READ_INTERVAL)
	_chat._process(VoiceCapture.READ_INTERVAL)
	assert_bool(_device.is_on).is_false()
