class_name HungerRules
extends RefCounted
## The hunger of the chef grows with the time of the match, and never goes back (GDD §5.4).
## Only the host has one.

## From now on it is in that phase, from 0. Each one is told once, the first one too.
signal phase_reached(phase: int)

const PECKISH: StringName = &"peckish"
const HUNGRY: StringName = &"hungry"
const RAVENOUS: StringName = &"ravenous"
## In the order of `hunger_phase_start`.
const PHASES: Array[StringName] = [PECKISH, HUNGRY, RAVENOUS]

## Seconds of the match at which each phase starts.
var _starts: PackedFloat64Array
var _elapsed: float = 0.0
var _next: int = 0


func _init(starts: PackedFloat64Array) -> void:
	_starts = starts


func advance(delta: float) -> void:
	_elapsed += delta
	while _next < _starts.size() and _elapsed >= _starts[_next]:
		_next += 1
		phase_reached.emit(_next - 1)
