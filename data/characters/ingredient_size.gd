class_name IngredientSize
extends Resource
## One of the sizes that the ingredients can have (GDD, Annex A.4), while the author chooses. The
## values live only in data/characters/sizes/. The whole match uses the same one.

## What changes with it: the names are the ones of CharacterData.
const BODY: Array[StringName] = [
	&"body_height",
	&"body_height_crouched",
	&"body_radius",
	&"camera_height",
	&"camera_height_crouched",
]
const WHOLE: float = 100.0

## Of the size that their models have.
@export var percent: int
## Of the ways that only the ingredients can use: they go through them crouched, and not standing.
@export var gap_height: float
@export var body_height: float
@export var body_height_crouched: float
@export var body_radius: float
@export var camera_height: float
@export var camera_height_crouched: float


func apply_to(character: CharacterData) -> void:
	for field: StringName in BODY:
		character.set(field, get(field))
	character.model_scale = percent / WHOLE


## Empty when everything is right. The rest is looked at in the characters that use it.
func find_problems() -> PackedStringArray:
	var problems: PackedStringArray = []
	if percent <= 0:
		problems.append("percent must be greater than 0")
	for field: StringName in BODY:
		var value: float = get(field)
		if value <= 0.0:
			problems.append("%s must be greater than 0" % field)
	if gap_height <= body_height_crouched or gap_height >= body_height:
		problems.append("gap_height must let them through only if they are crouched")
	return problems
