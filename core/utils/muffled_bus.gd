class_name MuffledBus
extends RefCounted
## A bus with a low-pass filter for a single sound, that sends to one of the four of the game.
## The filter of AudioStreamPlayer3D depends on its volume, and does nothing near. It goes away
## with whoever keeps it.

const FILTER: int = 0

static var _created: int = 0

var name: StringName

var _filter: AudioEffectLowPassFilter = AudioEffectLowPassFilter.new()


func _init(send: StringName) -> void:
	_created += 1
	name = StringName("%s%d" % [send, _created])
	var index: int = AudioServer.bus_count
	AudioServer.add_bus(index)
	AudioServer.set_bus_name(index, name)
	AudioServer.set_bus_send(index, send)
	AudioServer.add_bus_effect(index, _filter, FILTER)
	set_cutoff(Occlusion.OPEN_HZ)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		var index: int = AudioServer.get_bus_index(name)
		if index > 0:
			AudioServer.remove_bus(index)


func set_cutoff(hz: float) -> void:
	_filter.cutoff_hz = hz
	var index: int = AudioServer.get_bus_index(name)
	AudioServer.set_bus_effect_enabled(index, FILTER, hz < Occlusion.OPEN_HZ)


func cutoff() -> float:
	return _filter.cutoff_hz
