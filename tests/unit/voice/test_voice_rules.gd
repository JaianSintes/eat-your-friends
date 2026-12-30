class_name TestVoiceRules
extends GdUnitTestSuite
## When the voice is sent, who hears it and how loud.

const FAR: float = 15.0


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


func test_only_who_is_near_hears_a_player() -> void:
	var places: Dictionary[int, Vector3] = {
		1: Vector3.ZERO, 2: Vector3.RIGHT * 14.9, 3: Vector3.RIGHT * 15.0, 4: Vector3.LEFT
	}
	assert_array(VoiceLink.find_listeners(1, [1, 2, 3, 4], places, FAR)).is_equal(
		PackedInt32Array([2, 4])
	)
