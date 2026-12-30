class_name FireRules
extends RefCounted
## The fire of the kitchen (GDD §7.7): which stoves have oil, how long it has burnt and when there
## can be another one. Every machine counts the time from the same messages.

signal stage_changed(stage: StringName)

const OUT: StringName = &"out"
const BURNING: StringName = &"burning"
## In the main kitchen.
const SMOKE: StringName = &"smoke"
## The smoke is in the whole interior, and the chef hears nothing else.
const ALARM: StringName = &"alarm"
const NOWHERE: int = -1

var stage: StringName = OUT
## Where it burns.
var stove: int = NOWHERE
## Seconds until there can be another one.
var wait_left: float = 0.0

var _balance: BalanceConfig
var _oiled: Array[int] = []
var _elapsed: float = 0.0


func _init(balance: BalanceConfig) -> void:
	_balance = balance


func has_oil(index: int) -> bool:
	return index in _oiled


func is_burning() -> bool:
	return stage != OUT


## Enough for the emergency exit to be open.
func has_burnt_long() -> bool:
	return is_burning() and _elapsed >= _balance.fire_exit_unlock


## False if there is oil already, or that one is burning.
func pour(index: int) -> bool:
	if has_oil(index) or index == stove:
		return false
	_oiled.append(index)
	return true


## False if it cannot burn: only one at a time, with oil, and not just after another one.
func light(index: int) -> bool:
	if is_burning() or wait_left > 0.0 or not has_oil(index):
		return false
	_oiled.erase(index)
	stove = index
	_elapsed = 0.0
	_change_to(BURNING)
	return true


## False if nothing was burning.
func put_out() -> bool:
	if not is_burning():
		return false
	stove = NOWHERE
	wait_left = _balance.fire_cooldown
	_change_to(OUT)
	return true


func advance(delta: float) -> void:
	wait_left = maxf(wait_left - delta, 0.0)
	if not is_burning():
		return
	_elapsed += delta
	if _elapsed >= _balance.fire_alarm_start:
		_change_to(ALARM)
	elif _elapsed >= _balance.fire_smoke_start:
		_change_to(SMOKE)


func _change_to(new_stage: StringName) -> void:
	if stage != new_stage:
		stage = new_stage
		stage_changed.emit(stage)
