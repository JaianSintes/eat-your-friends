class_name FinaleRules
extends RefCounted
## The end of a long match (GDD §3.2 and §3.3): the last ingredient has to survive for a while,
## and the chef learns where the ones that are left are. Only the host has one.

## Only one ingredient is left. Once.
signal survivor_started
## The chef has to get the positions of everybody in play.
signal revealed
## The last one has survived the whole time.
signal survived

var _balance: BalanceConfig
var _is_survivor: bool = false
var _left: float = 0.0
## INF while nobody is being revealed.
var _until_reveal: float = INF


func _init(balance: BalanceConfig) -> void:
	_balance = balance


## Lets time pass, with how many ingredients are in play at the start of this step.
func advance(delta: float, in_play: int, is_exit_closed: bool) -> void:
	if in_play == 1 and not _is_survivor:
		_is_survivor = true
		_left = _balance.last_survivor_duration
		_until_reveal = _balance.last_survivor_reveal_interval
		survivor_started.emit()
		return
	if in_play == 0:
		return
	if in_play > 1 and is_exit_closed and is_inf(_until_reveal):
		_until_reveal = _balance.exit_closed_reveal_interval
		return
	_until_reveal -= delta
	if _is_survivor:
		_left -= delta
		if _left <= 0.0:
			survived.emit()
			return
	if _until_reveal <= 0.0:
		_until_reveal += (
			_balance.last_survivor_reveal_interval
			if _is_survivor
			else _balance.exit_closed_reveal_interval
		)
		revealed.emit()
