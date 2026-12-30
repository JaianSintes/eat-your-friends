class_name AbilityKeys
extends RefCounted
## What the local player does with the key of its ability (GDD §4.3). Most abilities are used at
## once. One that has to be held is used after a while without moving, and a tap of its key opens
## its wheel instead.

## To use it, or to stop it.
signal pressed
## To choose something for it.
signal tapped
## It begins to hold it for long enough not to be a tap.
signal holding

## Seconds. Less than this is a tap.
const TAP: float = 0.2
const NOT_HELD: float = -1.0
## It has already asked to use it.
const DONE: float = INF

var _held: float = NOT_HELD
## Seconds since the key was pressed, also the ones in which it could not begin.
var _pressed_for: float = 0.0


## In each physics step. `has_keys` is whether the player can do anything.
func update(delta: float, body: PlayerBase, has_keys: bool) -> void:
	var ability: Ability = body.ability
	var intent: PlayerIntent = body.intent
	if ability == null:
		return
	if ability.is_active or ability.hold_time() <= 0.0:
		_held = NOT_HELD
		if intent.wants_ability:
			pressed.emit()
	elif not has_keys or intent.is_interrupted:
		_held = NOT_HELD
	elif not intent.holds_ability:
		var was_tap: bool = _held != NOT_HELD and _pressed_for < TAP
		_held = NOT_HELD
		if was_tap:
			tapped.emit()
	elif _held == NOT_HELD:
		if intent.wants_ability:
			_held = 0.0
			_pressed_for = 0.0
	elif _held != DONE:
		_pressed_for += delta
		_hold(delta, ability)


## From 0 to 1, while it is getting ready.
func progress(ability: Ability) -> float:
	var is_ready: bool = ability != null and ability.is_preparing and _held != NOT_HELD
	return clampf(_held / ability.hold_time(), 0.0, 1.0) if is_ready else 0.0


func _hold(delta: float, ability: Ability) -> void:
	var was_ready: bool = _held > TAP
	if was_ready and not ability.is_preparing:
		# It has moved: the key has to be pressed again.
		_held = DONE
		return
	if _held + delta > TAP and not was_ready:
		# In the air, or while it waits, the time does not pass.
		if not ability.can_prepare():
			return
		holding.emit()
	_held += delta
	if _held >= ability.hold_time():
		_held = DONE
		pressed.emit()
