class_name Cooking
extends RefCounted
## What one appliance has inside (GDD §6.6). Every machine has the same one, and only the one of the
## host says when it is done.

enum Status { EMPTY, FILLING, COOKING, READY }

var status: Status = Status.EMPTY
## Only while it is filled.
var contents: Array[StringName] = []
## The one that cooks or is ready.
var recipe: StringName = &""
var remaining: float = 0.0

## The ones of this appliance.
var _recipes: Dictionary[StringName, RecipeData] = {}


func _init(recipes: Dictionary[StringName, RecipeData], appliance: StringName) -> void:
	for id: StringName in recipes:
		if recipes[id].appliance == appliance:
			_recipes[id] = recipes[id]


## Whether some recipe has that object together with what there is already.
func accepts(item: StringName) -> bool:
	if status > Status.FILLING or contents.has(item):
		return false
	var together: Array[StringName] = contents.duplicate()
	together.append(item)
	return not _find_recipes(together).is_empty()


## It begins to cook as soon as it has everything of a recipe. True if it does.
func add(item: StringName, duration: float) -> bool:
	contents.append(item)
	status = Status.FILLING
	for id: StringName in _find_recipes(contents):
		if _recipes[id].ingredients.size() == contents.size():
			recipe = id
			remaining = duration
			status = Status.COOKING
			return true
	return false


## True only in the step in which it is done.
func advance(delta: float) -> bool:
	if status != Status.COOKING:
		return false
	remaining = maxf(remaining - delta, 0.0)
	return is_zero_approx(remaining)


func finish() -> void:
	remaining = 0.0
	status = Status.READY


## Eaten, thrown away or taken out.
func clear() -> void:
	status = Status.EMPTY
	contents.clear()
	recipe = &""
	remaining = 0.0


## The ones that have all of those.
func _find_recipes(items: Array[StringName]) -> Array[StringName]:
	return _recipes.keys().filter(
		func(id: StringName) -> bool:
			return items.all(
				func(item: StringName) -> bool: return _recipes[id].ingredients.has(item)
			)
	)
