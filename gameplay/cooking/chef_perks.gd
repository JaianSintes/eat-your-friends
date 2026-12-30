class_name ChefPerks
extends RefCounted
## What the chef has got from the dishes that it has eaten (GDD §6.6): one of each, for the whole
## match or until it is spent. Each one goes by its dish. Every machine knows them.

const FASTER: StringName = &"rush_chili"
const QUICK_MARINADE: StringName = &"quick_marinade"
## Knives and thrown objects do nothing to it.
const TOUGH: StringName = &"tough_stew"
const KEEN_NOSE: StringName = &"keen_nose_soup"
const LONG_ARMS: StringName = &"long_spaghetti"
const FIREPROOF: StringName = &"fireproof_ice_cream"
const THIRD_TRAP: StringName = &"sticky_fondue"
## Spent by the next dish.
const EXPRESS: StringName = &"express_broth"
## The furniture that it closes gets stuck.
const LOCKS: StringName = &"lock_tart"
## It hears the tasks from anywhere.
const SNITCH: StringName = &"snitch_popcorn"
const MORE_SLOTS: StringName = &"sous_croissant"
## It does nothing yet.
const DISGUISE: StringName = &"chameleon_cake"

var _owned: Array[StringName] = []


## False if it already had it, or if it gives nothing.
func add(recipe: StringName) -> bool:
	if has(recipe) or recipe == DISGUISE:
		return false
	_owned.append(recipe)
	return true


func has(recipe: StringName) -> bool:
	return recipe in _owned


func spend(recipe: StringName) -> void:
	_owned.erase(recipe)


func all() -> Array[StringName]:
	return _owned
