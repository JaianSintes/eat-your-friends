class_name ExitDoor
extends Node3D
## The door of the loading bay (GDD §7.3), with a light for each task. It is a shutter that goes
## up only a bit: an ingredient goes under it standing, and the chef does not fit.

## Metres under the shutter once it is open. As in the gaps of the ingredients, the chef does
## not go in, not even crouched.
const OPENING: float = 1.3
const LIT: Color = Color(0.3, 1.0, 0.35)
## Provisional alarm, until M6. It has no place: everybody hears it, the chef too.
const NOTES: Array[float] = [880.0, 660.0]
const NOTE_SECONDS: float = 0.25
const ALARM_SECONDS: float = 4.0

var is_open: bool = false

var _alarm: AudioStreamPlayer

@onready var _shutter: Node3D = $ExitDoor
@onready var _gate: Gate = $ExitDoor/Gate
@onready var _lights: Node3D = $Lights
@onready var _crossing: Area3D = $Crossing


## Out of the match nobody hears it.
func _exit_tree() -> void:
	if is_instance_valid(_alarm):
		_alarm.queue_free()


func light_up(index: int) -> void:
	if index >= 0 and index < _lights.get_child_count():
		var light: MeshInstance3D = _lights.get_child(index)
		Lamp.light_up(light, LIT)


## At once: the way is free as soon as it is seen.
func open() -> void:
	is_open = true
	_shutter.position.y = OPENING
	_gate.open()
	_alarm = AudioManager.play(Tone.create(NOTES, NOTE_SECONDS, true), ALARM_SECONDS)


func close() -> void:
	is_open = false
	_shutter.position.y = 0.0
	_gate.close()


## Bodies that are under the shutter, or on the other side.
func find_crossing() -> Array[PlayerBase]:
	var found: Array[PlayerBase] = []
	for body: Node3D in _crossing.get_overlapping_bodies():
		if body is PlayerBase:
			found.append(body as PlayerBase)
	return found
