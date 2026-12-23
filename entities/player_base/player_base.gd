class_name PlayerBase
extends CharacterBody3D
## Body of a player: movement, posture and camera. In the machine of its owner it obeys the
## keys; in the others it goes where the network says.

## Seconds that the camera takes to go down or up. It changes nothing of the game.
const CROUCH_TIME: float = 0.12
## Parts of the radius of the body: enough to notice the edge of a box on which it still
## stands, up to the 45 degrees that the engine counts as floor.
const SUPPORT_WIDTH: float = 0.85
const SUPPORT_DROP: float = 0.35
## Metres, and how many times: enough to tell a body that falls from one that settles.
const FALL_STEP: float = 0.03
const FALL_STEPS: int = 4
const DEEPEST_FALL: float = 100.0

@export var data: CharacterData

var player_id: int = 0
var is_local: bool = false
var is_crouched: bool = false
## While it is false the keys do nothing, but the camera turns.
var can_move: bool = true
var intent: PlayerIntent = PlayerIntent.new()
var stamina: Stamina
var input: PlayerInput

var _jump: JumpWindow
var _takeoff: Vector3 = Vector3.ZERO
var _shape: CapsuleShape3D = CapsuleShape3D.new()
var _capsule: CapsuleMesh = CapsuleMesh.new()

@onready var sync: MovementSync = $MovementSync
@onready var interactor: Interactor = $Interactor
@onready var _collision: CollisionShape3D = $Collision
@onready var _visual: MeshInstance3D = $Visual
@onready var _head: Node3D = $Head
@onready var _camera: Camera3D = $Head/Camera
@onready var _flashlight: SpotLight3D = $Head/Flashlight
@onready var _states: StateMachine = $StateMachine


func _ready() -> void:
	set_physics_process(false)
	stamina = Stamina.new(data)
	_jump = JumpWindow.new(data)
	# Each player has its own: they do not crouch at the same time.
	_collision.shape = _shape
	_visual.mesh = _capsule
	_camera.fov = data.fov_horizontal
	_flashlight.spot_range = data.flashlight_range
	# The engine measures from the centre to the edge.
	_flashlight.spot_angle = data.flashlight_angle * 0.5
	collision_layer = CollisionLayers.INGREDIENTS
	collision_mask = CollisionLayers.WORLD | CollisionLayers.CHEF
	_set_height(data.body_height)
	_head.position.y = data.camera_height


## Call it after adding the player to the scene, already in its place.
func start(id: int, link: MovementLink, source: PlayerInput) -> void:
	player_id = id
	interactor.player_id = id
	is_local = source != null
	input = source
	_visual.visible = not is_local
	if is_local:
		_camera.make_current()
		_states.start()
		set_physics_process(true)
	else:
		# It moves in every frame, not in the physics steps.
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	sync.start(self, link)


func _process(delta: float) -> void:
	var height: float = data.camera_height_crouched if is_crouched else data.camera_height
	var range_of_camera: float = data.camera_height - data.camera_height_crouched
	var step: float = range_of_camera * delta / CROUCH_TIME
	_head.position.y = move_toward(_head.position.y, height, step)
	if is_local:
		# The camera turns at once with the mouse, not in the next physics step. The head is not
		# interpolated for this reason; its place still is, because it is the one of the body.
		_head.rotation = Vector3(input.pitch, input.yaw, 0.0)


func _physics_process(delta: float) -> void:
	intent = input.read(delta) if can_move else PlayerIntent.new()
	if intent.wants_flashlight:
		set_lit(not is_lit())
	_states.update(delta)
	var look: Basis = Basis.from_euler(Vector3(input.pitch, input.yaw, 0.0))
	interactor.is_active = can_move
	interactor.update(delta, intent.wants_interact, _head.global_position, look * Vector3.FORWARD)


## Moves with the horizontal speed of a state. The jump and the fall are the same in all.
func move(speed: float, delta: float) -> void:
	var forward: Vector3 = Vector3(intent.direction.x, 0.0, -intent.direction.y)
	var direction: Vector3 = forward.rotated(Vector3.UP, input.yaw)
	var is_grounded: bool = is_on_floor()
	var jumps: bool = (
		data.can_jump and _jump.advance(delta, is_grounded, intent.wants_jump) and can_stand()
	)
	var horizontal: Vector3 = (
		Motion.on_floor(direction, speed)
		if is_grounded
		else Motion.in_air(direction, speed, _takeoff, data.air_control)
	)
	if is_grounded or jumps:
		_takeoff = horizontal
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if jumps:
		velocity.y = Motion.jump_speed(data.jump_height, data.gravity)
	# Half of the gravity before moving and half after: so the height of the jump is exact.
	velocity.y -= data.gravity * delta * 0.5
	move_and_slide()
	if not is_on_floor():
		velocity.y -= data.gravity * delta * 0.5


## State of an ingredient on the floor, according to what the player wants.
func choose_ground_state() -> StringName:
	if intent.wants_crouch or not can_stand():
		return &"Crouch"
	if intent.direction.is_zero_approx():
		return &"Idle"
	return &"Sprint" if intent.wants_sprint and stamina.can_sprint() else &"Walk"


func set_crouched(value: bool) -> void:
	if value == is_crouched:
		return
	is_crouched = value
	_set_height(data.body_height_crouched if value else data.body_height)


## Everybody sees the light, the chef too (B3-D35).
func set_lit(value: bool) -> void:
	_flashlight.visible = value


func is_lit() -> bool:
	return _flashlight.visible


## Whether there is room above to stand up.
func can_stand() -> bool:
	if not is_crouched:
		return true
	var rise: Vector3 = Vector3.UP * (data.body_height - data.body_height_crouched)
	return not test_move(global_transform, rise)


## Highest speed in that posture, for the check of the host.
func allowed_speed(crouched: bool) -> float:
	return data.crouch_speed if crouched else data.sprint_speed


## Whether this body would be standing there, for the check of the host. A wall at its side does
## not hold it: the sphere is narrower than the body, and it hangs a bit below its feet.
func is_held_at(place: Vector3) -> bool:
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = data.body_radius * SUPPORT_WIDTH
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform.origin = place + Vector3.UP * data.body_radius * (1.0 - SUPPORT_DROP)
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
		return true
	return not _would_fall_from(place)


## Between a box and a wall the body can be held by its sides, with nothing below. The engine
## counts it as floor, so here it is let go, to see whether it goes down.
func _would_fall_from(place: Vector3) -> bool:
	var body: Transform3D = Transform3D(Basis.IDENTITY, place)
	var hit: KinematicCollision3D = KinematicCollision3D.new()
	for _step: int in FALL_STEPS:
		var motion: Vector3 = Vector3.DOWN * FALL_STEP
		for _slide: int in max_slides:
			if not test_move(body, motion, hit):
				body.origin += motion
				break
			body.origin += hit.get_travel()
			motion = hit.get_remainder().slide(hit.get_normal())
	return place.y - body.origin.y > FALL_STEP * FALL_STEPS * 0.5


## Whether the body is out of walls and furniture, for the check of the host. It is as narrow as
## the sphere that looks for the support: so that one only finds what is really below.
func fits_at(place: Vector3) -> bool:
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = data.body_radius * SUPPORT_WIDTH
	capsule.height = data.body_height_crouched - data.body_radius * (1.0 - SUPPORT_WIDTH) * 2.0
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.transform.origin = place + Vector3.UP * data.body_height_crouched * 0.5
	query.collision_mask = CollisionLayers.WORLD
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## Whether there is a floor below, at any distance: who crosses the last one has none.
func is_over_ground(place: Vector3) -> bool:
	var from: Vector3 = place + Vector3.UP * data.body_height_crouched * 0.5
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from, from + Vector3.DOWN * DEEPEST_FALL, CollisionLayers.WORLD
	)
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Where this player speaks and hears from.
func head() -> Node3D:
	return _head


func teleport(place: Vector3) -> void:
	global_position = place
	velocity = Vector3.ZERO
	_takeoff = Vector3.ZERO
	reset_physics_interpolation()


func state_at(time: float) -> MovementState:
	var look: Vector2 = Vector2(input.yaw, input.pitch)
	return MovementState.create(time, global_position, look, is_crouched, is_lit())


## Another player: puts it where the network says.
func show_state(state: MovementState) -> void:
	global_position = state.position
	_visual.rotation.y = state.look.x
	_head.rotation = Vector3(state.look.y, state.look.x, 0.0)
	set_crouched(state.is_crouched)
	set_lit(state.is_lit)


## The origin is always at the feet.
func _set_height(height: float) -> void:
	_shape.radius = data.body_radius
	_shape.height = height
	_capsule.radius = data.body_radius
	_capsule.height = height
	_collision.position.y = height * 0.5
	_visual.position.y = height * 0.5
