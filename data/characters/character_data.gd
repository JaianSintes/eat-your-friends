class_name CharacterData
extends Resource
## Numbers of one character (GDD, Annex A.2 and A.3). The values live only in the .tres files.
##
## A field that does not apply to a character stays at 0: the chef has no stamina, and its
## standing speed comes from BalanceConfig.chef_speed_by_phase.

## The chef can be captured by nobody.
const NEVER_CAPTURED: int = 0
const COMMON: Array[StringName] = [
	&"crouch_speed",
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
	&"gravity",
	&"coyote_time",
	&"jump_buffer",
	&"air_control",
	&"flashlight_range",
	&"flashlight_angle",
]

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


func is_ingredient() -> bool:
	return captures_to_eliminate != NEVER_CAPTURED


## Fields without a valid value. Empty when everything is right.
func find_problems() -> PackedStringArray:
	var problems: PackedStringArray = []
	var needed: Array[StringName] = COMMON.duplicate()
	if is_ingredient():
		needed.append_array(ONLY_INGREDIENTS)
	for field: StringName in needed:
		var value: float = get(field)
		if value <= 0.0:
			problems.append("%s must be greater than 0" % field)
	if captures_to_eliminate < 0:
		problems.append("captures_to_eliminate cannot be negative")
	if body_height_crouched >= body_height:
		problems.append("body_height_crouched must be less than body_height")
	if camera_height >= body_height or camera_height_crouched >= body_height_crouched:
		problems.append("the camera must be inside the body")
	return problems
