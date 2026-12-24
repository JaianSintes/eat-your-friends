class_name Ability
extends Node
## Component of an ingredient (GDD §4.3): what its ability does. AbilityLink decides when it can
## be used, and every machine has the one of each player.

## It is over, in this machine.
signal ended

## There is nothing to use it on.
const NOTHING: int = -1

var body: PlayerBase
var data: AbilityData
var link: AbilityLink
## From its start until its end, in this machine.
var is_active: bool = false
## What its player has chosen to use, if there is something to choose. It travels with the key.
var option: int = 0


## Whether it goes on until its player stops it. The same key does it, and it waits from then on.
func lasts() -> bool:
	return false


## Key of the text of what is chosen, or empty.
func option_text() -> String:
	return ""


## Only for who uses it: one of the keys to choose, from 0.
func pick(_option: int) -> void:
	pass


## Only on the host: what it would do now with that option, or NOTHING. Then it is not used and
## it costs nothing.
func choose(_option: int) -> int:
	return 0


## In every machine, with what the host has chosen. False if that makes no sense.
func start(_choice: int) -> bool:
	return true


## Only for who uses it, in each physics step of the state UsingAbility. False when it is over.
func move(_delta: float) -> bool:
	return false


## Whether it is the one of who plays in this machine.
func is_own() -> bool:
	return body.player_id == link.multiplayer.get_unique_id()


## In every machine, when its time passes or when the host says it.
func finish() -> void:
	if is_active:
		is_active = false
		ended.emit()


## Only for who uses it: it does not move the body any more.
func leave() -> void:
	pass
