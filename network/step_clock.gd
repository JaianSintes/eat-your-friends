class_name StepClock
extends RefCounted
## Time of each physics step, for the states that are sent.
##
## The steps run at the pace of the frames: some late, some two in a row. With the time of the
## system, the others would see sudden changes of speed. This one goes almost at a regular pace.
##
## It is never ahead of the system: who receives the states takes the fastest one as the
## reference, and would run out of them from then on.

## Part of the difference with the time of the system that each frame corrects.
const CORRECTION: float = 0.05

var _time: float = 0.0
## Time of the system in the step before.
var _last_now: float = -INF


func advance(step: float, now: float) -> float:
	if not is_finite(_last_now):
		_time = now
	elif now - _last_now > step * 0.5:
		# Another frame. The steps of the one before had all run, so what was missing is a delay.
		_time += (_last_now - _time) * CORRECTION
	_last_now = now
	# After a pause the engine still runs some steps, one after another, and each one needs its
	# own time. What does not fit in them is lost: the player was frozen.
	var to_come: float = (Engine.max_physics_steps_per_frame - 1) * step
	_time = minf(maxf(_time + step, now - to_come), now)
	return _time
