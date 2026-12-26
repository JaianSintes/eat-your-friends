class_name SoundLibrary
extends Resource
## The sounds that the author has chosen, by their name (B4-D21). The ones that are missing are
## made by code.

const PATH: String = "res://data/sounds/sounds.tres"
const STEP: StringName = &"step"
const CHEF_STEP: StringName = &"chef_step"
## Of the provisional ones: hertz, seconds and how fast they fade.
const SKETCHES: Dictionary[StringName, Array] = {
	STEP: [150.0, 0.08, 45.0],
	CHEF_STEP: [62.0, 0.18, 22.0],
}

static var _sketches: Dictionary[StringName, AudioStream] = {}

@export var streams: Dictionary[StringName, AudioStream] = {}


func find(id: StringName) -> AudioStream:
	if streams.has(id):
		return streams[id]
	if not _sketches.has(id):
		var sketch: Array = SKETCHES[id]
		var hertz: float = sketch[0]
		var seconds: float = sketch[1]
		var fall: float = sketch[2]
		_sketches[id] = Tone.create([hertz], seconds, false, fall)
	return _sketches[id]
