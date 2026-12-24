class_name ExitDoor
extends Node3D
## The door of the loading bay (GDD §7.3), with a light for each task. It is a shutter that goes
## up only a bit: an ingredient goes under it standing, and the chef does not fit.

## Metres under the shutter once it is open. As in the gaps of the ingredients, the chef does
## not go in, not even crouched.
const OPENING: float = 1.3
const LIT: Color = Color(0.3, 1.0, 0.35)
## Provisional alarm, until M6: two notes, made here because there are no sounds yet.
const NOTES: Array[float] = [880.0, 660.0]
const NOTE_SECONDS: float = 0.25
const ALARM_SECONDS: float = 4.0
const MIX_RATE: int = 22050
const LOUDNESS: float = 0.25

@onready var _shutter: Node3D = $ExitDoor
@onready var _gate: Gate = $ExitDoor/Gate
@onready var _lights: Node3D = $Lights
@onready var _crossing: Area3D = $Crossing
@onready var _alarm: AudioStreamPlayer = $Alarm


func light_up(index: int) -> void:
	if index >= 0 and index < _lights.get_child_count():
		var light: MeshInstance3D = _lights.get_child(index)
		Lamp.light_up(light, LIT)


## At once: the way is free as soon as it is seen.
func open() -> void:
	_shutter.position.y = OPENING
	_alarm.stream = _create_alarm()
	_alarm.play()
	get_tree().create_timer(ALARM_SECONDS, false).timeout.connect(_alarm.stop)


func close() -> void:
	_shutter.position.y = 0.0
	_gate.close()


## Bodies that are under the shutter, or on the other side.
func find_crossing() -> Array[PlayerBase]:
	var found: Array[PlayerBase] = []
	for body: Node3D in _crossing.get_overlapping_bodies():
		if body is PlayerBase:
			found.append(body as PlayerBase)
	return found


## The same everywhere: everybody hears it, the chef too.
func _create_alarm() -> AudioStreamWAV:
	var data: PackedByteArray = []
	var samples: int = int(NOTE_SECONDS * MIX_RATE)
	data.resize(samples * NOTES.size() * 2)
	for note: int in NOTES.size():
		for index: int in samples:
			var wave: float = sin(TAU * NOTES[note] * index / MIX_RATE) * LOUDNESS
			data.encode_s16((note * samples + index) * 2, int(wave * 32767.0))
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = samples * NOTES.size()
	return stream
