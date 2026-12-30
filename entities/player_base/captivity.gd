class_name Captivity
extends Node
## What happens to the body of an ingredient that is not free to move: the chef carries it, it
## marinates in its post, or it is out of the match (GDD §6.1), or it hides inside some furniture
## (GDD §7.5), or it is in a trap (GDD §7.6). Its keys do nothing, except the camera.
##
## Every machine places the body on its own, from the chef that it shows: it moves as smoothly
## as the chef does.

## The local player wants to come out of where it hides.
signal leave_pressed
## The local player presses one of its keys to move, in a trap.
signal struggled(way: StringName)

## Metres in front of the chef, and below its eyes, where it carries the middle of its prey.
const ARMS_LENGTH: float = 0.75
const ARMS_DROP: float = 0.85
## Metres between the wall and who is carried: its camera must not see the other side.
const WALL_MARGIN: float = 0.3

## Where it starts to move again: who comes out of some furniture is crouched, and it stands up as
## always.
const FREE: StringName = &"Idle"
const CROUCHED: StringName = &"Crouch"
const CARRIED: StringName = &"Carried"
const MARINATING: StringName = &"Marinating"
const ELIMINATED: StringName = &"Eliminated"
const ESCAPED: StringName = &"Escaped"
const HIDDEN: StringName = &"Hidden"
const TRAPPED: StringName = &"Trapped"
## What the key does while it hides.
const LEAVE_PROMPT: String = "INTERACT_HIDEOUT_LEAVE"

## It hides in closed furniture: the chef cannot grab it.
var is_sheltered: bool = false

var _body: PlayerBase
## Name of its state, or empty while it is free.
var _state: StringName = &""
var _carrier: PlayerBase


func _ready() -> void:
	set_process(false)
	# After the chef has moved in this frame.
	process_priority = 1


## Who leaves the session while it is carried takes no other state: its body disappears first.
func _exit_tree() -> void:
	if _state == CARRIED:
		_show_load(false)


func start(body: PlayerBase) -> void:
	_body = body


func is_active() -> bool:
	return not _state.is_empty()


## Name of its state, or empty while it is free.
func state_name() -> StringName:
	return _state


func be_carried(carrier: PlayerBase) -> void:
	_enter(CARRIED)
	_body.visual.do_once(LookMoves.GRABBED)
	_carrier = carrier
	_show_load(true)
	if is_instance_valid(carrier):
		carrier.visual.do_once(LookMoves.GRAB)
	set_process(true)
	_process(0.0)


## `seat` is where its feet go.
func be_placed(seat: Vector3) -> void:
	if is_instance_valid(_carrier):
		_carrier.visual.do_once(LookMoves.PLACE)
	_enter(MARINATING)
	_body.teleport(seat)


## Eliminated or escaped: the body disappears, and its camera stays where it was.
func be_out(state: StringName) -> void:
	_enter(state)
	_body.hide()


## In some furniture, crouched. While it is closed nobody sees it. `yaw` is the way out.
func be_hidden(place: Vector3, yaw: float, is_closed: bool) -> void:
	if _state != HIDDEN:
		_enter(HIDDEN)
		_body.set_crouched(true)
		_body.visual.rotation.y = yaw
		# In every machine: who watches the match may be looking through its eyes.
		_body.head().rotation = Vector3(0.0, yaw, 0.0)
		_body.interactor.note = LEAVE_PROMPT
		if _body.is_local:
			_body.input.yaw = yaw
			_body.input.pitch = 0.0
	is_sheltered = is_closed
	_body.visual.visible = not is_closed
	_body.teleport(place)


## The local player presses the key while it hides.
func ask_to_leave() -> void:
	leave_pressed.emit()


## Out of the furniture, if nobody has taken it out before.
func come_out(place: Vector3) -> void:
	if _state == HIDDEN:
		_stop_hiding()
		_stand_at(place)


## In a trap, in the posture that it had: there may be no room above. It is still in the way.
func be_trapped(place: Vector3) -> void:
	var was_crouched: bool = _body.is_crouched
	_enter(TRAPPED)
	_body.set_crouched(was_crouched)
	_body.collision_layer = CollisionLayers.INGREDIENTS
	_body.teleport(place)


## The local player presses one of its keys to move while it is in a trap.
func struggle(way: StringName) -> void:
	struggled.emit(way)


## Out of the trap, if nobody has taken it out before.
func be_freed() -> void:
	if _state == TRAPPED:
		_stand_at(_body.global_position)


## The chef has let it go. It is not cooked: it has not been in its post.
func be_dropped(place: Vector3) -> void:
	if _state == CARRIED:
		set_process(false)
		_show_load(false)
		_stand_at(place)


## Rescued.
func be_released(place: Vector3) -> void:
	_stand_at(place)
	_body.visual.set_cooked()
	_body.visual.do_once(LookMoves.RESCUED)


## With its keys and its body back.
func _stand_at(place: Vector3) -> void:
	_state = &""
	_body.collision_layer = CollisionLayers.INGREDIENTS
	if _body.is_local:
		_body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	_body.teleport(place)
	_body.sync.restart(place)
	_body.enter_state(CROUCHED if _body.is_crouched else FREE)


func _process(_delta: float) -> void:
	# The chef can have left the session.
	if is_instance_valid(_carrier):
		_body.global_position = _find_arms()


func _enter(state: StringName) -> void:
	set_process(false)
	# Later on, that chef can have somebody else in its arms.
	if _state == CARRIED:
		_show_load(false)
	_stop_hiding()
	_state = state
	_body.knockdown.stop()
	# It moves in every frame, not in the physics steps.
	_body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_body.collision_layer = 0
	_body.velocity = Vector3.ZERO
	_body.set_lit(false)
	_body.set_crouched(false)
	_body.enter_state(state)


func _stop_hiding() -> void:
	is_sheltered = false
	_body.visual.show()
	_body.interactor.note = ""


## The chef can have left the session.
func _show_load(is_loaded: bool) -> void:
	if is_instance_valid(_carrier):
		_carrier.visual.moves.is_loaded = is_loaded


## In front of the chef, or closer if there is a wall.
func _find_arms() -> Vector3:
	var head: Node3D = _carrier.head()
	var feet: Vector3 = _carrier.global_position
	if _carrier.is_physics_interpolated():
		# Only the local chef: for the others the engine would give an older place.
		feet = _carrier.get_global_transform_interpolated().origin
	feet.y += maxf(head.position.y - ARMS_DROP - _body.data.body_height * 0.5, 0.0)
	var forward: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, head.rotation.y)
	var eyes: Vector3 = feet + Vector3.UP * _body.data.camera_height
	var line: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		eyes, eyes + forward * (ARMS_LENGTH + WALL_MARGIN), CollisionLayers.WORLD
	)
	var hit: Dictionary = _body.get_world_3d().direct_space_state.intersect_ray(line)
	if hit.is_empty():
		return feet + forward * ARMS_LENGTH
	var wall: Vector3 = hit["position"]
	return feet + forward * maxf(eyes.distance_to(wall) - WALL_MARGIN, 0.0)
