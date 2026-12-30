class_name RecipeData
extends Resource
## One of the dishes that the chef can cook (GDD §6.6). Its identifier is the name of its file.

enum Difficulty { EASY, MEDIUM, HARD }

const NAME_KEY: String = "RECIPE_%s"
## What it gives to the chef.
const EFFECT_KEY: String = "RECIPE_%s_EFFECT"

## In the order in which the book says them.
@export var ingredients: Array[StringName] = []
## The kind of appliance that cooks it.
@export var appliance: StringName
@export var difficulty: Difficulty = Difficulty.EASY


func find_problems() -> PackedStringArray:
	var problems: PackedStringArray = []
	if ingredients.is_empty():
		problems.append("it has no ingredients")
	if appliance.is_empty():
		problems.append("it has no appliance")
	return problems


static func name_key_of(id: StringName) -> String:
	return NAME_KEY % String(id).to_upper()


static func effect_key_of(id: StringName) -> String:
	return EFFECT_KEY % String(id).to_upper()
