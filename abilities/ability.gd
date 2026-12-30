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
## Its player holds the key, and it is about to begin.
var is_preparing: bool = false
## What its player has chosen to use, if there is something to choose. It travels with the key.
var option: int = 0


## Whether it goes on until its player stops it. The same key does it, and it waits from then on.
func lasts() -> bool:
	return false


## Key of the text of what is chosen, or empty.
func option_text() -> String:
	return ""


## Keys of the texts of what can be chosen in its wheel.
func options() -> Array[String]:
	return []


## Only for who uses it: what it chooses in the wheel, from 0.
func pick(new_option: int) -> void:
	if new_option >= 0 and new_option < options().size():
		option = new_option


## Seconds with the key pressed until it is used. 0 to use it at once.
func hold_time() -> float:
	return 0.0


## Only for who uses it: whether it can begin to hold it now.
func can_prepare() -> bool:
	return link.cooldowns.left_of(body.player_id) <= 0.0


## In every machine: its player begins to hold the key, or stops before its time.
func prepare(value: bool) -> void:
	is_preparing = value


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
