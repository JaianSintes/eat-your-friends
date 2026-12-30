class_name ItemKeys
extends Node
## What the local player wants to do with the objects that it carries (GDD §7.4). It only asks:
## the host decides.

signal slot_chosen(slot: int)
signal dropped
## Of what it has in its hand.
signal used
## The key is let go, or it cannot use it any more.
signal use_ended
signal charge_started
## Seconds with the key held.
signal thrown(seconds: float)

const NOT_CHARGING: float = -1.0
const NO_SLOT: int = -1
## Seconds that an answer of the host can take. After them, what was asked for does not count.
const LONGEST_WAIT: float = 1.0

## What it carries, as the host says. Null out of a match.
var pockets: Pockets

var _charged: float = NOT_CHARGING
var _was_held: bool = false
var _is_using: bool = false
## What it has asked for and the host has not said yet: the wheel can turn faster than that.
var _asked: int = NO_SLOT
var _waited: float = 0.0
var _seen: int = 0


## In each physics step. `can_use` is whether its hands are free.
func update(delta: float, intent: PlayerIntent, can_use: bool) -> void:
	if pockets == null:
		return
	_listen(delta)
	if can_use:
		_choose_slot(intent)
	# What it has asked for arrives before what it asks for next.
	var slot: int = pockets.active if _asked == NO_SLOT else _asked
	var is_ready: bool = can_use and pockets.at(slot) != Pockets.NOTHING
	if is_ready and intent.wants_drop:
		dropped.emit()
	if is_ready and intent.wants_use:
		used.emit()
		_is_using = true
	if _is_using and not (is_ready and intent.holds_use):
		_is_using = false
		use_ended.emit()
	_charge(delta, intent.holds_throw, is_ready and not intent.is_interrupted)


## From 0 to 1, or NOT_CHARGING.
func charge() -> float:
	if _charged == NOT_CHARGING:
		return NOT_CHARGING
	return minf(_charged / GameConfig.balance.throw_charge_time, 1.0)


## What the host has said since the last step.
func _listen(delta: float) -> void:
	_waited += delta
	if _seen != pockets.active:
		_seen = pockets.active
		if _asked == NO_SLOT:
			# Something else has come to its hand.
			_charged = NOT_CHARGING
	if _asked == _seen:
		_asked = NO_SLOT
	elif _asked != NO_SLOT and _waited > LONGEST_WAIT:
		_asked = NO_SLOT
		_charged = NOT_CHARGING


func _choose_slot(intent: PlayerIntent) -> void:
	var now: int = pockets.active if _asked == NO_SLOT else _asked
	var wanted: int = now
	if intent.slot > 0 and intent.slot <= pockets.size():
		wanted = intent.slot - 1
	elif intent.slot_step != 0:
		wanted = posmod(now + intent.slot_step, pockets.size())
	if wanted != now:
		_asked = wanted
		_waited = 0.0
		_charged = NOT_CHARGING
		slot_chosen.emit(wanted)


## A key that was already held when the object came to its hand does not count.
func _charge(delta: float, is_held: bool, is_ready: bool) -> void:
	if not is_ready:
		_charged = NOT_CHARGING
	elif is_held and not _was_held:
		_charged = 0.0
		charge_started.emit()
	elif _charged != NOT_CHARGING:
		_charged += delta
		if not is_held:
			thrown.emit(_charged)
			_charged = NOT_CHARGING
	_was_held = is_held
