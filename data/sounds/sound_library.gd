class_name SoundLibrary
extends Resource
## The sounds that the author has chosen, by their name (B4-D21). The ones that are missing are
## made by code.

const PATH: String = "res://data/sounds/sounds.tres"
const STEP: StringName = &"step"
const CHEF_STEP: StringName = &"chef_step"
const JUMP: StringName = &"jump"
const LAND: StringName = &"land"
const SCARE: StringName = &"scare"
const GRABBED: StringName = &"grabbed"
const MARINATE: StringName = &"marinate"
const RESCUED: StringName = &"rescued"
const CHEF_GRAB: StringName = &"chef_grab"
const CHEF_MISS: StringName = &"chef_miss"
const CHEF_LAUGH: StringName = &"chef_laugh"
const CHEF_INHALE: StringName = &"chef_inhale"
## Followed by the phase of the hunger that starts.
const CHEF_ROAR: String = "chef_roar_%s"
## Followed by the ability.
const ABILITY: String = "ability_%s"
const CAMOUFLAGE_END: StringName = &"camouflage_end"
const ABILITY_FAILED: StringName = &"ability_failed"
const FUSE_TAKE: StringName = &"fuse_take"
const SAW: StringName = &"saw"
const LEVER: StringName = &"lever"
const HATCH: StringName = &"hatch"
const SWITCH: StringName = &"switch"
const SWITCH_RESET: StringName = &"switch_reset"
const TASK_DONE: StringName = &"task_done"
const EXIT_ALARM: StringName = &"exit_alarm"
const EXIT_CLOSED: StringName = &"exit_closed"
const LAST_SURVIVOR: StringName = &"last_survivor"
const REVEALED: StringName = &"revealed"
const VICTORY: StringName = &"victory"
const DEFEAT: StringName = &"defeat"
const UI_HOVER: StringName = &"ui_hover"
const UI_ACCEPT: StringName = &"ui_accept"
const UI_CANCEL: StringName = &"ui_cancel"
const UI_ERROR: StringName = &"ui_error"
## They go on until somebody stops them.
const LOOPS: Array[StringName] = [SAW, EXIT_ALARM]
## Of the provisional ones: the hertz of each note, seconds of each one and how fast they fade.
const SKETCHES: Dictionary[StringName, Array] = {
	STEP: [[150.0], 0.08, 45.0],
	CHEF_STEP: [[62.0], 0.18, 22.0],
	JUMP: [[300.0, 420.0], 0.05, 6.0],
	LAND: [[110.0], 0.12, 30.0],
	SCARE: [[700.0, 950.0, 620.0], 0.08, 2.0],
	GRABBED: [[880.0, 990.0, 740.0, 990.0], 0.09, 1.0],
	MARINATE: [[392.0, 330.0, 262.0], 0.22, 3.0],
	RESCUED: [[523.0, 659.0, 784.0], 0.1, 3.0],
	CHEF_GRAB: [[140.0, 105.0], 0.1, 8.0],
	CHEF_MISS: [[165.0, 124.0, 98.0], 0.09, 5.0],
	CHEF_LAUGH: [[196.0, 165.0, 196.0, 165.0, 131.0], 0.13, 7.0],
	CHEF_INHALE: [[330.0, 370.0, 415.0, 466.0, 523.0, 587.0, 659.0, 740.0], 0.25, 0.0],
	&"chef_roar_hungry": [[70.0, 58.0, 74.0, 52.0], 0.3, 1.0],
	&"chef_roar_ravenous": [[62.0, 48.0, 66.0, 44.0, 58.0, 40.0], 0.35, 0.5],
	&"ability_vision": [[660.0, 880.0], 0.15, 4.0],
	&"ability_dash": [[220.0, 294.0, 392.0], 0.06, 2.0],
	&"ability_roll": [[180.0, 210.0, 180.0, 210.0], 0.08, 4.0],
	&"ability_camouflage": [[494.0, 370.0], 0.08, 10.0],
	CAMOUFLAGE_END: [[370.0, 494.0], 0.08, 10.0],
	ABILITY_FAILED: [[220.0, 165.0], 0.12, 0.0],
	FUSE_TAKE: [[587.0, 740.0], 0.06, 8.0],
	SAW: [[310.0, 240.0], 0.22, 5.0],
	LEVER: [[130.0, 175.0], 0.08, 15.0],
	HATCH: [[98.0, 87.0, 98.0], 0.1, 6.0],
	SWITCH: [[440.0], 0.08, 25.0],
	SWITCH_RESET: [[330.0, 247.0], 0.12, 5.0],
	TASK_DONE: [[523.0, 659.0, 784.0, 1047.0], 0.12, 3.0],
	EXIT_ALARM: [[880.0, 660.0], 0.25, 0.0],
	EXIT_CLOSED: [[440.0, 330.0, 220.0], 0.25, 2.0],
	LAST_SURVIVOR: [[523.0, 659.0, 784.0], 0.18, 0.0],
	REVEALED: [[196.0, 147.0], 0.18, 0.0],
	VICTORY: [[523.0, 659.0, 784.0, 1047.0, 784.0, 1047.0], 0.16, 1.5],
	DEFEAT: [[392.0, 370.0, 349.0, 330.0], 0.3, 1.5],
	UI_HOVER: [[1200.0], 0.03, 60.0],
	UI_ACCEPT: [[660.0, 880.0], 0.05, 15.0],
	UI_CANCEL: [[660.0, 440.0], 0.05, 15.0],
	UI_ERROR: [[330.0, 311.0], 0.12, 4.0],
}

static var _sketches: Dictionary[StringName, AudioStream] = {}

@export var streams: Dictionary[StringName, AudioStream] = {}


func find(id: StringName) -> AudioStream:
	if streams.has(id):
		return streams[id]
	if not _sketches.has(id):
		var sketch: Array = SKETCHES[id]
		var notes: Array[float] = []
		var written: Array = sketch[0]
		notes.assign(written)
		var seconds: float = sketch[1]
		var fall: float = sketch[2]
		_sketches[id] = Tone.create(notes, seconds, LOOPS.has(id), fall)
	return _sketches[id]
