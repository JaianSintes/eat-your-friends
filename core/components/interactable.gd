class_name Interactable
extends Area3D
## Volume that a player can point at and use. It decides nothing and sends nothing: the host
## does it, in InteractionLink, and every machine hears about it in these signals.

## Somebody has used it: at once, or after holding the key for the whole time.
signal used(player_id: int)
## Somebody has let go of one that keeps its progress: the seconds done until now.
signal kept(seconds: float)

const GROUP: StringName = &"interactable"
const INGREDIENT: int = 1
const CHEF: int = 2

## The same in every machine, and different from the others of the level.
@export var id: StringName
@export var kind: StringName
## Key of the text that says what it does.
@export var prompt: String
## Another key, for the texts that name what it is.
@export var prompt_detail: String
## Who can use it.
@export_flags("Ingredients", "Chef") var roles: int = INGREDIENT
## Seconds with the key pressed. 0 to use it at once.
@export var hold_time: float = 0.0
## How many players can hold it at the same time.
@export var max_users: int = 1
## The next one goes on from where the last one let go. Only with one user at a time.
@export var keeps_progress: bool = false

## Who is holding it, as the host says. Change it with `set_users`.
var users: PackedInt32Array = []
## Seconds held until now, as the host says. Always 0 if it does not keep its progress.
var done: float = 0.0
## Other conditions, depending on the player.
var can_use: Callable = func(_player_id: int) -> bool: return true

## For each user, the number of the press that the host has accepted.
var _presses: PackedInt32Array = []


func _ready() -> void:
	add_to_group(GROUP)
	collision_layer = CollisionLayers.INTERACTABLES
	collision_mask = 0
	monitoring = false


## The host says who is holding it, with which press of each one, and what was already done.
func set_users(
	player_ids: PackedInt32Array, presses: PackedInt32Array, seconds: float = 0.0
) -> void:
	users = player_ids
	_presses = presses
	if keeps_progress and player_ids.is_empty():
		done = seconds
		kept.emit(done)


## The match is over: nobody holds it, and nothing else happens.
func let_everybody_go() -> void:
	users = []
	_presses = []


## With the delay, the answer to an old press can arrive after pressing again.
func is_held_with(player_id: int, press: int) -> bool:
	var index: int = users.find(player_id)
	return index >= 0 and index < _presses.size() and _presses[index] == press


## The host says that it has been used.
func announce_use(player_id: int) -> void:
	used.emit(player_id)


## Whether there is room for that player, who could already be holding it.
func has_room_for(player_id: int) -> bool:
	return users.has(player_id) or users.size() < max_users


func is_for(is_the_chef: bool) -> bool:
	return roles & (CHEF if is_the_chef else INGREDIENT) != 0


func is_available_to(player_id: int) -> bool:
	return has_room_for(player_id) and can_use.call(player_id)
