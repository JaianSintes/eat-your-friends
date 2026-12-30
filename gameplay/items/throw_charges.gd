class_name ThrowCharges
extends RefCounted
## For how long each player has been charging its throw, as the host knows it (TECH_SPEC §5.12).

## Seconds. The tests give their own, so that they do not wait.
var clock: Callable = func() -> float: return Time.get_ticks_usec() / 1_000_000.0

var _since: Dictionary[int, float] = {}


func start(player_id: int) -> void:
	_since[player_id] = clock.call()


func cancel(player_id: int) -> void:
	_since.erase(player_id)


func clear() -> void:
	_since.clear()


## The ones that count of the ones that it says: not more than since it started, with a margin,
## because that can arrive later than its player counts it. The charge ends.
func finish(player_id: int, seconds: float) -> float:
	var now: float = clock.call()
	var highest: float = now - _since.get(player_id, now) + GameConfig.balance.throw_latency_margin
	_since.erase(player_id)
	return minf(seconds, highest)
