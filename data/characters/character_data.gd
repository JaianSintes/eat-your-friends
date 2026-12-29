class_name CharacterData
extends Resource
## Numbers and model of one character (GDD, Annex A.2 and A.3). The values live only in the .tres
## files.
##
## A field that does not apply to a character stays at 0: the chef has no stamina, and its
## standing speed comes from BalanceConfig.chef_speed_by_phase. The body and the camera of the
## ingredients are not in their files: GameConfig puts there the ones of an IngredientSize.

const COMMON: Array[StringName] = [
	&"crouch_speed",
	&"gravity",
	&"air_control",
	&"body_height",
	&"body_height_crouched",
	&"body_radius",
	&"camera_height",
	&"camera_height_crouched",
	&"fov_horizontal",
]
const ONLY_INGREDIENTS: Array[StringName] = [
	&"walk_speed",
	&"sprint_speed",
	&"stamina_duration",
	&"stamina_regen_delay",
	&"stamina_refill_time",
	&"jump_height",
	&"coyote_time",
	&"jump_buffer",
	&"flashlight_range",
	&"flashlight_angle",
	&"captures_to_eliminate",
]
const ONLY_CHEF: Array[StringName] = [&"step_height"]
const MODELS: Array[StringName] = [&"model", &"squat", &"hands"]
const ONLY_INGREDIENTS_MODELS: Array[StringName] = [&"cooked_model"]

@export_group("Look")
## The cooked one is for who has been rescued, and the half-cooked one, if there is one, only for
## the first time. Nobody rescues the chef.
@export var model: PackedScene
@export var half_cooked_model: PackedScene
@export var cooked_model: PackedScene
## How it looks when it crouches.
@export var squat: SquatPose
## What its player sees of itself.
@export var hands: PackedScene

@export_group("Movement")
@export var walk_speed: float
@export var sprint_speed: float
@export var crouch_speed: float
@export var stamina_duration: float
@export var stamina_regen_delay: float
@export var stamina_refill_time: float
@export var step_height: float

@export_group("Jump")
@export var can_jump: bool
@export var jump_height: float
@export var gravity: float
@export var coyote_time: float
@export var jump_buffer: float
@export var air_control: float

@export_group("Body and camera")
@export var body_height: float
@export var body_height_crouched: float
@export var body_radius: float
@export var camera_height: float
@export var camera_height_crouched: float
@export var fov_horizontal: float
@export var flashlight_range: float
@export var flashlight_angle: float

@export_group("Capture")
@export var captures_to_eliminate: int

## How big its model is shown. It comes with the size.
var model_scale: float = 1.0


## Fields without a valid value. Empty when everything is right. The role comes from outside:
## deduced from the data, an ingredient with a missing field would pass as a chef.
func find_problems(is_chef: bool) -> PackedStringArray:
	var problems: PackedStringArray = []
	for field: StringName in COMMON + (ONLY_CHEF if is_chef else ONLY_INGREDIENTS):
		if _number(field) <= 0.0:
			problems.append("%s must be greater than 0" % field)
	for field: StringName in ONLY_INGREDIENTS if is_chef else ONLY_CHEF:
		if _number(field) != 0.0:
			problems.append("%s does not apply to this character" % field)
	if can_jump == is_chef:
		problems.append("can_jump must be true for the ingredients and false for the chef")
	if not is_chef and not (crouch_speed < walk_speed and walk_speed < sprint_speed):
		problems.append("the speeds must grow: crouch_speed, walk_speed, sprint_speed")
	if body_height_crouched >= body_height:
		problems.append("body_height_crouched must be less than body_height")
	if camera_height >= body_height or camera_height_crouched >= body_height_crouched:
		problems.append("the camera must be inside the body")
	for field: StringName in MODELS + ([] if is_chef else ONLY_INGREDIENTS_MODELS):
		if get(field) == null:
			problems.append("%s is missing" % field)
	return problems


## What it goes up from the floor on its own: the ingredients jump, and the chef goes up steps.
func highest_rise() -> float:
	return jump_height if can_jump else step_height


func _number(field: StringName) -> float:
	var value: float = get(field)
	return value
