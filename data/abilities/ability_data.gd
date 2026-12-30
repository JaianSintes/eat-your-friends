class_name AbilityData
extends Resource
## Numbers of one ability (GDD, Annex A.4). The values live only in the .tres files. A field that
## does not apply to an ability stays at 0.

const FIELDS: Dictionary[StringName, Array] = {
	&"camouflage": [&"disguise_hold_time", &"cooldown"],
	&"roll":
	[
		&"max_duration",
		&"cooldown",
		&"flat_speed",
		&"slope_min_angle",
		&"slope_acceleration",
		&"max_speed",
		&"steering_factor",
	],
	&"vision": [&"radius", &"highlight_duration", &"cooldown"],
	&"dash":
	[
		&"distance",
		&"duration",
		&"push_distance",
		&"push_height",
		&"tumble_distance",
		&"knockdown_duration",
		&"cooldown",
	],
}

@export var cooldown: float

@export_group("Camouflage")
@export var disguise_hold_time: float

@export_group("Roll")
@export var max_duration: float
@export var flat_speed: float
@export var slope_min_angle: float
@export var slope_acceleration: float
@export var max_speed: float
@export var steering_factor: float

@export_group("Vision")
@export var radius: float
@export var highlight_duration: float

@export_group("Dash")
@export var distance: float
@export var duration: float
@export var push_distance: float
@export var push_height: float
@export var tumble_distance: float
@export var knockdown_duration: float


## Fields without a valid value for that ability. Empty when everything is right.
func find_problems(id: StringName) -> PackedStringArray:
	var problems: PackedStringArray = []
	for property: Dictionary in get_property_list():
		if not property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			continue
		var field: StringName = property["name"]
		var value: float = get(field)
		if FIELDS[id].has(field):
			# Not a number is never more.
			if not value > 0.0:
				problems.append("%s must be greater than 0" % field)
		elif value != 0.0:
			problems.append("%s does not apply to this ability" % field)
	if id == &"roll" and max_speed < flat_speed:
		problems.append("max_speed must not be less than flat_speed")
	return problems
