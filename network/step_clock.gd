class_name StepClock
extends RefCounted
## Time of each physics step, for the states that are sent.
##
## The steps run at the pace of the frames: some late, some two in a row. With the time of the
## system, the others would see sudden changes of speed. This one goes almost at a regular pace.
##
## It is never ahead of the system: who receives the states takes the fastest one as the
## reference, and would run out of them from then on.

## Part of the difference with the time of the system that each step corrects.
const CORRECTION: float = 0.05
## A longer pause, in seconds, is real: the player was frozen.
const MAX_LAG: float = 0.1

var _time: float = 0.0


func advance(step: float, now: float) -> float:
	_time += step
	var lag: float = now - _time
	_time += lag if lag > MAX_LAG else lag * CORRECTION
	_time = minf(_time, now)
	return _time
