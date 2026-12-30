class_name Gestures
extends RefCounted
## What a player is doing, besides moving, for the body that the others see and for the hands that
## it sees. Each machine finds it in what it already knows of that player: there is no message.


## In each frame, for the bodies and the hands that are seen.
static func show(body: PlayerBase) -> void:
	var moves: LookMoves = body.visual.moves
	moves.deed = _find_deed(body)
	moves.is_airborne = (
		not body.captivity.is_active() and not body.probe.is_held_at(body.global_position)
	)


static func _find_deed(body: PlayerBase) -> StringName:
	match body.captivity.state_name():
		Captivity.CARRIED, Captivity.TRAPPED:
			return LookMoves.CARRIED
		Captivity.MARINATING:
			return LookMoves.MARINATE
	if body.ability is Dash and body.ability.is_active:
		return LookMoves.DASH
	if body is Chef and (body as Chef).meal.is_active:
		return LookMoves.CARRY
	if body is Chef and _is_smelling(body as Chef):
		return LookMoves.SMELL
	return LookMoves.USE if body.interactor.is_using else &""


static func _is_smelling(chef: Chef) -> bool:
	return chef.smell != null and chef.smell.is_active
