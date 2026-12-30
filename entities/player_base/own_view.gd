class_name OwnView
extends Node
## What is seen through the eyes of a player (GDD §10.2): its camera is in the head of the same
## body that the others see, and it goes and turns with it. For the player of this machine, and
## for who it follows when it is out of the match.
##
## It is only for the eyes: where the player looks and speaks from does not change.

## The camera is already where it goes in this frame.
signal moved
signal switched(is_active: bool)

## Seconds to get used to a posture: who runs leans forward all the time, and only the change
## turns the view.
const GET_USED: float = 0.4
## Metres from the camera to a wall. The nearest thing that it draws is inside.
const ROOM: float = 0.09
## Metres per second that the camera goes up after a step of the stairs.
const RISE_SPEED: float = 3.0

## Metres that the body has gone up at once, on a step, and the camera has not yet.
var drop: float = 0.0

var _body: PlayerBase
var _camera: Camera3D
var _used_to: Quaternion = Quaternion.IDENTITY
var _lean: Quaternion = Quaternion.IDENTITY
var _is_active: bool = false


func _ready() -> void:
	set_process(false)


func start(body: PlayerBase, camera: Camera3D) -> void:
	_body = body
	_camera = camera
	body.visual.drawn.connect(_follow)


func is_active() -> bool:
	return _is_active


## Its own head would be in front of everything.
func set_active(value: bool) -> void:
	_is_active = value
	_body.visual.set_seen_from_inside(value)
	_used_to = Quaternion.IDENTITY
	_lean = Quaternion.IDENTITY
	_camera.transform = Transform3D.IDENTITY
	if value:
		_camera.make_current()
	set_process(value)
	switched.emit(value)


func _process(delta: float) -> void:
	drop = move_toward(drop, 0.0, RISE_SPEED * delta)
	# An object has no head: it looks from where the rules say.
	if not _body.visual.is_drawn():
		_camera.transform = Transform3D.IDENTITY
		moved.emit()


## The skeleton of its body has moved.
func _follow() -> void:
	if not _is_active or not _body.visual.is_drawn():
		return
	var look: CharacterLook = _body.visual
	var head: Node3D = _body.head()
	var seen: Transform3D = look.head_pose()
	var straight: Basis = Basis(Vector3.UP, look.rotation.y)
	var posture: Basis = look.posture()
	var sway: Quaternion = ((straight * posture).inverse() * seen.basis).get_rotation_quaternion()
	# To crouch does not take the view away from what it looks at, not even for a moment.
	var lean: Quaternion = look.squat.turned()
	_used_to = lean * _lean.inverse() * _used_to
	_lean = lean
	# With the computer busy, the engine says that some frames last less than nothing.
	var delta: float = maxf(get_process_delta_time(), 0.0)
	_used_to = _used_to.slerp(sway, 1.0 - exp(-delta / GET_USED))
	var turned: Basis = head.basis
	if GameConfig.settings.does_view_roll:
		sway *= _used_to.inverse()
		turned = straight * posture * Basis(sway) * straight.inverse() * turned
	elif not posture.is_equal_approx(Basis.IDENTITY):
		# On its side, and without turning, it would look from the floor.
		seen.origin = head.position
	_place(seen.origin + Vector3.DOWN * drop, turned)
	moved.emit()


## In the axes of the body, that never turns: only its look does. The head can go out of the room
## that the body takes, so the walls stop it.
func _place(eyes: Vector3, turned: Basis) -> void:
	var middle: Vector3 = _body.to_local(_body.centre())
	var way: Vector3 = eyes - middle
	eyes = middle + way * _find_room(_body.centre(), _body.global_basis * way)
	_camera.transform = _body.head().transform.affine_inverse() * Transform3D(turned, eyes)


## The part of that way without a wall.
func _find_room(from: Vector3, way: Vector3) -> float:
	var ball: SphereShape3D = SphereShape3D.new()
	ball.radius = ROOM
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform.origin = from
	query.motion = way
	query.collision_mask = CollisionLayers.WORLD
	return _body.get_world_3d().direct_space_state.cast_motion(query)[0]
