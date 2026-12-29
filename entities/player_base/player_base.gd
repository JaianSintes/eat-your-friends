class_name PlayerBase
extends CharacterBody3D
## Body of a player: movement, posture and camera. In the machine of its owner it obeys the
## keys; in the others it goes where the network says.

## The local player wants to use its ability.
signal ability_pressed

## Seconds that the camera takes to go down or up. It changes nothing of the game.
const CROUCH_TIME: float = 0.12
## Metres per second at which two bodies that overlap get apart: more than anybody runs.
const SEPARATION_SPEED: float = 10.0

@export var data: CharacterData

var player_id: int = 0
var is_local: bool = false
var is_crouched: bool = false
## While it is false the keys do nothing, but the camera turns.
var can_move: bool = true
## It looks like an object: it only looks around and speaks.
var is_disguised: bool = false
## Null for the chef, and out of a match.
var ability: Ability
var intent: PlayerIntent = PlayerIntent.new()
var stamina: Stamina
var input: PlayerInput
## What the host asks to check the movement.
var probe: BodyProbe
## Layer of the characters that do not let it through.
var solid_characters: int = CollisionLayers.CHEF

var _jump: JumpWindow
var _view: RollingView = RollingView.new()
var _takeoff: Vector3 = Vector3.ZERO
var _shape: CapsuleShape3D = CapsuleShape3D.new()

## What the others see.
@onready var visual: CharacterLook = $Visual
@onready var sync: MovementSync = $MovementSync
@onready var interactor: Interactor = $Interactor
@onready var captivity: Captivity = $Captivity
@onready var knockdown: Knockdown = $Knockdown
@onready var hands: OwnHands = $Head/Camera/Hands
@onready var _footsteps: Footsteps = $Footsteps
@onready var _leaps: Leaps = $Leaps
@onready var _collision: CollisionShape3D = $Collision
@onready var _head: Node3D = $Head
@onready var _camera: Camera3D = $Head/Camera
@onready var _flashlight: SpotLight3D = $Head/Flashlight
@onready var _states: StateMachine = $StateMachine


func _ready() -> void:
	set_physics_process(false)
	stamina = Stamina.new(data)
	_jump = JumpWindow.new(data)
	probe = BodyProbe.new(self)
	captivity.start(self)
	knockdown.start(self)
	# Each player has its own: they do not crouch at the same time.
	_collision.shape = _shape
	visual.start(data)
	_camera.fov = GameConfig.field_of_view(data)
	_flashlight.spot_range = data.flashlight_range
	_flashlight.shadow_enabled = GameConfig.graphics.has_flashlight_shadow
	# The engine measures from the centre to the edge.
	_flashlight.spot_angle = data.flashlight_angle * 0.5
	collision_layer = CollisionLayers.INGREDIENTS
	collision_mask = CollisionLayers.WORLD
	_set_height(data.body_height)
	_head.position.y = data.camera_height


## Call it after adding the player to the scene, already in its place.
func start(id: int, link: MovementLink, source: PlayerInput) -> void:
	player_id = id
	interactor.player_id = id
	is_local = source != null
	input = source
	visual.visible = not is_local
	if is_local:
		_camera.make_current()
		hands.start(self)
		_states.start()
		set_physics_process(true)
	else:
		# It moves in every frame, not in the physics steps.
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	sync.start(self, link)
	_footsteps.start(self)
	_leaps.start(self)


func _process(delta: float) -> void:
	var height: float = data.camera_height_crouched if is_crouched else data.camera_height
	var range_of_camera: float = data.camera_height - data.camera_height_crouched
	var step: float = range_of_camera * delta / CROUCH_TIME
	_head.position.y = move_toward(_head.position.y, height, step)
	_camera.fov = GameConfig.field_of_view(data)
	if is_local:
		# The camera turns at once with the mouse, not in the next physics step. The head is not
		# interpolated for this reason; its place still is, because it is the one of the body.
		_head.rotation = Vector3(input.pitch, input.yaw, 0.0)
		_view.advance(delta, _is_rolling(), velocity, data.body_radius)
		_camera.basis = _view.turn_in(_head.basis)
	elif visual.is_visible_in_tree():
		Gestures.show(self)


func _physics_process(delta: float) -> void:
	var has_keys: bool = can_move and not captivity.is_active() and not knockdown.is_active()
	intent = input.read(delta) if has_keys else PlayerIntent.new()
	if intent.wants_flashlight and not is_disguised:
		set_lit(not is_lit())
	if intent.disguise > 0 and ability != null:
		ability.pick(intent.disguise - 1)
	if intent.wants_ability:
		ability_pressed.emit()
	_states.update(delta)
	var look: Basis = Basis.from_euler(Vector3(input.pitch, input.yaw, 0.0))
	interactor.is_active = has_keys and can_use_objects()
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
	_fall_and_slide(horizontal, delta)


## Something else moves it: an ability, or a push. Its keys do not count, but it falls the same.
## Who was crouched stands up when it lets the key go and there is room.
func glide(horizontal: Vector3, delta: float) -> void:
	_jump.advance(delta, is_on_floor(), false)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	_fall_and_slide(horizontal, delta)
	set_crouched(is_crouched and (knockdown.is_active() or intent.wants_crouch or not can_stand()))


func _fall_and_slide(horizontal: Vector3, delta: float) -> void:
	# Half of the gravity before moving and half after: so the height of the jump is exact.
	velocity.y -= data.gravity * delta * 0.5
	_before_moving(horizontal * delta)
	move_and_slide()
	_keep_apart(delta)
	if not is_on_floor():
		velocity.y -= data.gravity * delta * 0.5


## State on the floor, according to what the player wants.
func choose_ground_state() -> StringName:
	if intent.wants_crouch or not can_stand():
		return &"Crouch"
	if intent.direction.is_zero_approx():
		return &"Idle"
	return &"Sprint" if intent.wants_sprint and stamina.can_sprint() else &"Walk"


## For what the host decides. Only the local player has states: the others are only shown.
func enter_state(state_name: StringName) -> void:
	if is_local:
		_states.change_to(state_name)


func set_crouched(value: bool) -> void:
	if value != is_crouched:
		is_crouched = value
		_set_height(data.body_height_crouched if value else data.body_height)


## Everybody sees the light, the chef too (B3-D35). Who has no flashlight never turns it on, and
## neither does who is disguised, whatever its machine says.
func set_lit(value: bool) -> void:
	_flashlight.visible = value and not is_disguised and data.flashlight_range > 0.0


func is_lit() -> bool:
	return _flashlight.visible


## Somebody out of the match looks through its eyes: its body would be in the way.
func set_watched(is_watched: bool) -> void:
	visual.visible = not is_watched and not is_local
	if is_watched:
		_camera.make_current()


## Whether there is room above to stand up.
func can_stand() -> bool:
	var rise: Vector3 = Vector3.UP * (data.body_height - data.body_height_crouched)
	return not is_crouched or not test_move(global_transform, rise)


## Highest speed in that posture, for the check of the host.
func allowed_speed(crouched: bool) -> float:
	return data.crouch_speed if crouched else top_speed()


## Standing, without sprinting.
func walk_speed() -> float:
	return data.walk_speed


func top_speed() -> float:
	return data.sprint_speed


## Tasks and rescues are for the ingredients (TECH_SPEC §9.2).
func can_use_objects() -> bool:
	return not is_disguised


## Where this player speaks and hears from.
func head() -> Node3D:
	return _head


## From the body to what it sees, also while its view rolls.
func eyes() -> Transform3D:
	return _head.transform * _camera.transform


## Middle of the body, in its current posture.
func centre() -> Vector3:
	return _collision.global_position


func teleport(place: Vector3) -> void:
	global_position = place
	velocity = Vector3.ZERO
	_takeoff = Vector3.ZERO
	reset_physics_interpolation()
	_footsteps.start_again()
	_leaps.start_again()


func state_at(time: float) -> MovementState:
	var look: Vector2 = Vector2(input.yaw, input.pitch)
	return MovementState.create(time, global_position, look, is_crouched, is_lit())


## Another player: puts it where the network says.
func show_state(state: MovementState) -> void:
	global_position = state.position
	visual.rotation.y = state.look.x
	_head.rotation = Vector3(state.look.y, state.look.x, 0.0)
	set_crouched(state.is_crouched)
	set_lit(state.is_lit)


## The others are seen in the past, so two bodies can overlap. The engine would take them apart
## in any direction, also through the floor or a wall: here it is only to the sides, and the
## level stops it. For the same reason, nobody stands on the head of another.
func _keep_apart(delta: float) -> void:
	var way: Vector3 = probe.find_way_out().limit_length(SEPARATION_SPEED * delta)
	for _slide: int in max_slides:
		if way.is_zero_approx():
			return
		var hit: KinematicCollision3D = move_and_collide(way)
		if hit == null:
			return
		way = hit.get_remainder().slide(hit.get_normal())


## For who does something else with the way ahead in this step.
func _before_moving(_motion: Vector3) -> void:
	pass


## The origin is always at the feet.
func _set_height(height: float) -> void:
	_shape.radius = data.body_radius
	_shape.height = height
	_collision.position.y = height * 0.5
	visual.set_crouched(is_crouched)


## Only for who plays: with its ability, and not because somebody has knocked it down. It stops
## with its body, without waiting for the host to say that it is over.
func _is_rolling() -> bool:
	return ability is Roll and ability.is_active and _states.current.name == &"UsingAbility"
