class_name SteamVoice
extends VoiceDevice
## The microphone, recorded and compressed by Steam.


func has_microphone() -> bool:
	return true


func start() -> void:
	SteamService.start_voice()


func stop() -> void:
	SteamService.stop_voice()


func read(_elapsed: float) -> PackedByteArray:
	return SteamService.read_voice()


func decode(packet: PackedByteArray) -> PackedByteArray:
	return SteamService.decode_voice(packet, SAMPLE_RATE)
