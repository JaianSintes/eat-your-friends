class_name Gestures
extends RefCounted
## What the others see that a player is doing, besides moving. Each machine finds it in what it
## already knows of that player: there is no message for it.


## In each frame, for the bodies that are seen.
static func show(body: PlayerBase) -> void:
	var moves: LookMoves = body.visual.moves
	moves.deed = _find_deed(body)
	moves.is_airborne = (
		not body.captivity.is_active() and not body.probe.is_held_at(body.global_position)
	)


static func _find_deed(body: PlayerBase) -> StringName:
	match body.captivity.state_name():
		Captivity.CARRIED:
			return LookMoves.CARRIED
		Captivity.MARINATING:
			return LookMoves.MARINATE
	if body.ability is Dash and body.ability.is_active:
		return LookMoves.DASH
	if body is Chef and _is_smelling(body as Chef):
		return LookMoves.SMELL
	return LookMoves.USE if body.interactor.is_using else &""


static func _is_smelling(chef: Chef) -> bool:
	return chef.smell != null and chef.smell.is_active
