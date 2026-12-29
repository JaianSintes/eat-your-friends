class_name PlayerInput
extends Node
## Keyboard and mouse of the local player. Without the mouse captured (a menu is open), the
## character receives nothing.

const MAX_PITCH: float = deg_to_rad(89.0)
const DISGUISES: int = 4
const SLOTS: int = 5

var yaw: float = 0.0
var pitch: float = 0.0

var _is_crouched: bool = false


func _unhandled_input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and is_captured():
		turn(angles(motion.screen_relative, GameConfig.settings))


## What the mouse turns, in radians.
static func angles(motion: Vector2, settings: UserSettings) -> Vector2:
	var way: Vector2 = Vector2(1.0, -1.0 if settings.is_vertical_inverted else 1.0)
	return motion * way * settings.mouse_sensitivity


static func is_captured() -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


## Radians to the right and down.
func turn(by: Vector2) -> void:
	yaw = wrapf(yaw - by.x, -PI, PI)
	pitch = clampf(pitch - by.y, -MAX_PITCH, MAX_PITCH)


func read(_delta: float) -> PlayerIntent:
	if is_captured():
		return read_keys()
	var intent: PlayerIntent = PlayerIntent.new()
	intent.is_interrupted = true
	# Who has it toggled does not stand up in its hiding place for opening the menu.
	_is_crouched = _is_crouched and GameConfig.settings.is_crouch_toggled
	intent.wants_crouch = _is_crouched
	return intent


## What the keys ask for, also with a menu open.
func read_keys() -> PlayerIntent:
	var intent: PlayerIntent = PlayerIntent.new()
	intent.direction = Input.get_vector("move_left", "move_right", "move_back", "move_forward")
	intent.wants_sprint = Input.is_action_pressed("sprint")
	if not GameConfig.settings.is_crouch_toggled:
		_is_crouched = Input.is_action_pressed("crouch")
	elif Input.is_action_just_pressed("crouch"):
		_is_crouched = not _is_crouched
	intent.wants_crouch = _is_crouched
	intent.wants_jump = Input.is_action_just_pressed("jump")
	intent.wants_interact = Input.is_action_pressed("interact")
	intent.wants_grab = Input.is_action_just_pressed("grab")
	intent.holds_grab = Input.is_action_pressed("grab")
	intent.wants_flashlight = Input.is_action_just_pressed("flashlight")
	intent.wants_ability = Input.is_action_just_pressed("ability")
	intent.wants_smell = Input.is_action_just_pressed("smell")
	intent.wants_drop = Input.is_action_just_pressed("drop_item")
	intent.wants_use = Input.is_action_just_pressed("use_item")
	intent.holds_throw = Input.is_action_pressed("throw_item")
	intent.slot_step = (
		int(Input.is_action_just_pressed("slot_next"))
		- int(Input.is_action_just_pressed("slot_prev"))
	)
	for number: int in range(1, SLOTS + 1):
		if Input.is_action_just_pressed("slot_%d" % number):
			intent.slot = number
	for number: int in range(1, DISGUISES + 1):
		if Input.is_action_just_pressed("disguise_%d" % number):
			intent.disguise = number
	return intent
