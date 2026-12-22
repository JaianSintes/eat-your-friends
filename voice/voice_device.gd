class_name VoiceDevice
extends RefCounted
## Gives the voice of the local player in packets, and turns the packets of anybody into sound.

## Enough for a voice, and half of the work of 48,000.
const SAMPLE_RATE: int = 24000


## Whether it hears something by itself. If not, it only sounds with the key held.
func has_microphone() -> bool:
	return false


func start() -> void:
	pass


## What was already recorded can still be read.
func stop() -> void:
	pass


## The next packet, or empty. `_elapsed` are the seconds since the last time.
func read(_elapsed: float) -> PackedByteArray:
	return PackedByteArray()


## Samples of 16 bits, one channel. Empty if the packet is not valid.
func decode(_packet: PackedByteArray) -> PackedByteArray:
	return PackedByteArray()
