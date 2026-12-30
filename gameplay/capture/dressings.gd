class_name Dressings
extends RefCounted
## The condiments that each ingredient of a match needs before it marinates, and the ones that it
## already has (GDD §6.1). Every machine has the same one: without a player in it, there is nothing
## to wait for.

var _recipes: Dictionary[int, Array] = {}
var _done: Dictionary[int, Array] = {}


## With the number of the match, the same in every machine: each ingredient gets `count` of the
## condiments, all of them different.
static func draw(
	random_seed: int, players: Array[int], condiments: Array[StringName], count: int
) -> Dressings:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	# Not the numbers of the tasks, that come out of the same seed.
	random.seed = hash([random_seed, "dressings"])
	var drawn: Dressings = Dressings.new()
	var ids: Array[int] = players.duplicate()
	ids.sort()
	for player_id: int in ids:
		var left: Array[StringName] = condiments.duplicate()
		left.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
		var recipe: Array[StringName] = []
		while recipe.size() < count and not left.is_empty():
			recipe.append(left.pop_at(random.randi_range(0, left.size() - 1)))
		drawn._recipes[player_id] = recipe
	return drawn


## In the order of the players of the match.
func player_ids() -> Array[int]:
	return _recipes.keys()


func recipe_of(player_id: int) -> Array[StringName]:
	var recipe: Array[StringName] = []
	if _recipes.has(player_id):
		recipe.assign(_recipes[player_id])
	return recipe


func missing_of(player_id: int) -> Array[StringName]:
	var done: Array = _done[player_id] if _done.has(player_id) else []
	return recipe_of(player_id).filter(func(id: StringName) -> bool: return not id in done)


## It is never undone, not even by a rescue. False if it does not need that one.
func apply(player_id: int, condiment: StringName) -> bool:
	if not condiment in missing_of(player_id):
		return false
	if not _done.has(player_id):
		_done[player_id] = []
	_done[player_id].append(condiment)
	return true
