class_name LobbyChoices
extends RefCounted
## What each player has said in the lobby (GDD §2.2): whether it wants to be the chef, which
## ingredient it wants and whether it is ready. Pure: the host has the good one, and the others
## a copy.

const NOTHING: StringName = &""

var _ingredients: Dictionary[int, StringName] = {}
var _wants_chef: Dictionary[int, bool] = {}
var _is_ready: Dictionary[int, bool] = {}


## Returns false, without changes, if it does not exist or somebody else has it. With NOTHING,
## it lets go the one that it had, if any.
func choose(player_id: int, ingredient: StringName) -> bool:
	if ingredient == NOTHING:
		_ingredients.erase(player_id)
		return true
	var is_ingredient: bool = ingredient in GameConfig.CHARACTERS and ingredient != GameConfig.CHEF
	if not is_ingredient or not owner_of(ingredient) in [0, player_id]:
		return false
	_ingredients[player_id] = ingredient
	return true


func want_chef(player_id: int, value: bool) -> void:
	_wants_chef[player_id] = value


func set_ready(player_id: int, value: bool) -> void:
	_is_ready[player_id] = value


func forget(player_id: int) -> void:
	_ingredients.erase(player_id)
	_wants_chef.erase(player_id)
	_is_ready.erase(player_id)


## After a match, each one has to say it again.
func clear_ready() -> void:
	_is_ready.clear()


func ingredient_of(player_id: int) -> StringName:
	return _ingredients.get(player_id, NOTHING)


## Who has that ingredient, or 0.
func owner_of(ingredient: StringName) -> int:
	var player_id: Variant = _ingredients.find_key(ingredient)
	return player_id if player_id != null else 0


func wants_chef(player_id: int) -> bool:
	return _wants_chef.get(player_id, false)


## The host does not say it: it is who starts.
func is_ready(player_id: int) -> bool:
	return player_id == SessionLink.HOST_ID or _is_ready.get(player_id, false)


func are_ready(player_ids: PackedInt32Array) -> bool:
	return Array(player_ids).all(is_ready)
