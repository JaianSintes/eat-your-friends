class_name ExitRules
extends RefCounted
## State of the exit (GDD §7.3): it opens once, for some seconds, and then it closes for ever.
## It is apart from the phase of the match (TECH_SPEC §5.3). Only the host has one.

enum Status { UNOPENED, OPEN, CLOSED }

## Seconds after closing in which the host still accepts who crosses. Each player closes its own
## door when the message arrives: until then it can go in, and its body arrives here later. Who
## crossed in time for its own eyes has to escape, and not be shut outside.
const LATE: float = Gate.LATE

var status: Status = Status.UNOPENED
## Seconds left while it is open.
var remaining: float = 0.0

var _late_left: float = 0.0


## False if it has already been opened.
func open(duration: float) -> bool:
	if status != Status.UNOPENED:
		return false
	status = Status.OPEN
	remaining = duration
	return true


## Lets time pass. True only in the step in which it closes.
func advance(delta: float) -> bool:
	if status == Status.CLOSED:
		_late_left = maxf(_late_left - delta, 0.0)
	if status != Status.OPEN:
		return false
	remaining = maxf(remaining - delta, 0.0)
	if remaining > 0.0:
		return false
	status = Status.CLOSED
	_late_left = LATE
	return true


func lets_out() -> bool:
	return status == Status.OPEN or _late_left > 0.0
