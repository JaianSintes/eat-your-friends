class_name Captivity
extends Node
## What happens to the body of a captured ingredient (GDD §6.1): the chef carries it, it
## marinates in its post, or it is out of the match. Its keys do nothing, except the camera.
##
## Every machine places the body on its own, from the chef that it shows: it moves as smoothly
## as the chef does.

## Metres in front of the chef, and below its eyes, where it carries the middle of its prey.
const ARMS_LENGTH: float = 0.75
const ARMS_DROP: float = 0.85
## Metres between the wall and who is carried: its camera must not see the other side.
const WALL_MARGIN: float = 0.3

## Where it starts to move again.
const FREE: StringName = &"Idle"
const CARRIED: StringName = &"Carried"
const MARINATING: StringName = &"Marinating"
const ELIMINATED: StringName = &"Eliminated"
const ESCAPED: StringName = &"Escaped"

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


## Rescued: it stands there, with its keys and its body back.
func be_released(place: Vector3) -> void:
	_state = &""
	_body.collision_layer = CollisionLayers.INGREDIENTS
	if _body.is_local:
		_body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	_body.teleport(place)
	_body.sync.restart(place)
	_body.enter_state(FREE)
	_body.visual.set_cooked()
	_body.visual.do_once(LookMoves.RESCUED)


func _process(_delta: float) -> void:
	# The chef can have left the session.
	if is_instance_valid(_carrier):
		_body.global_position = _find_arms()


func _enter(state: StringName) -> void:
	set_process(false)
	# Later on, that chef can have somebody else in its arms.
	if _state == CARRIED:
		_show_load(false)
	_state = state
	_body.knockdown.stop()
	# It moves in every frame, not in the physics steps.
	_body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_body.collision_layer = 0
	_body.velocity = Vector3.ZERO
	_body.set_lit(false)
	_body.set_crouched(false)
	_body.enter_state(state)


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
