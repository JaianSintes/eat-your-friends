class_name ConnectionMonitor
extends RefCounted
## Finds who has not answered for too long. It works the same with every transport.

## Most of the limit that one frame can use up: a process that freezes must not blame the
## others for its own pause.
const MAX_FRAME_SHARE: float = 0.1

var _timeout: float
var _silence: Dictionary[int, float] = {}


func _init(timeout: float) -> void:
	_timeout = timeout


func track(peer_id: int) -> void:
	_silence[peer_id] = 0.0


func forget(peer_id: int) -> void:
	_silence.erase(peer_id)


func heard(peer_id: int) -> void:
	if _silence.has(peer_id):
		_silence[peer_id] = 0.0


## Lets time pass and returns who has just used up the limit. They are no longer tracked.
func advance(delta: float) -> PackedInt32Array:
	var lost: PackedInt32Array = []
	for peer_id: int in _silence:
		_silence[peer_id] += minf(delta, _timeout * MAX_FRAME_SHARE)
		if _silence[peer_id] >= _timeout:
			lost.append(peer_id)
	for peer_id: int in lost:
		forget(peer_id)
	return lost
