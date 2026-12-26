class_name Footsteps
extends PlacedSound
## The steps of a player, in every machine: each one finds them in how that body moves. How far
## they are heard is a rule of the game (GDD §9).

const SOUNDS: SoundLibrary = preload(SoundLibrary.PATH)
## Metres between two steps.
const STRIDE: float = 1.6
const CROUCHED_STRIDE: float = 0.9
## Metres in one frame. More than this is not to walk: it has been put in another place.
const LONGEST: float = 1.5
## Seconds that it takes to believe a change of speed: the network moves the others in jerks.
const STEADY: float = 0.08
## Metres per second. Slower than this, it stands.
const SLOWEST: float = 0.3
## The own ones are at the ears, and they would cover the ones of the others. For who watches
## that player, they are the own ones too.
const OWN_DB: float = -14.0
## Not all the steps are the same.
const LOWEST_PITCH: float = 0.92
const HIGHEST_PITCH: float = 1.08

var _body: PlayerBase
var _last_place: Vector3 = Vector3.ZERO
var _travelled: float = 0.0
var _speed: float = 0.0


func _ready() -> void:
	super()
	is_frequent = true
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	var step: Vector3 = global_position - _last_place
	_last_place = global_position
	step.y = 0.0
	var metres: float = step.length()
	if metres > LONGEST or not _can_step():
		_travelled = 0.0
		_speed = 0.0
		return
	_speed = lerpf(_speed, metres / delta, 1.0 - exp(-delta / STEADY))
	if _speed < SLOWEST:
		_travelled = 0.0
		return
	_travelled += metres
	if _travelled >= (CROUCHED_STRIDE if _body.is_crouched else STRIDE):
		_travelled = 0.0
		_take_step()


func start(body: PlayerBase) -> void:
	_body = body
	_last_place = global_position
	set_physics_process(true)


## Decibels for what that body does, for who hears it here.
static func own_gain(body: PlayerBase) -> float:
	var listener: Camera3D = body.get_viewport().get_camera_3d()
	return OWN_DB if listener != null and body.is_ancestor_of(listener) else 0.0


## Metres that a step reaches at that speed.
static func reach(is_chef: bool, is_crouched: bool, speed: float, data: CharacterData) -> float:
	var balance: BalanceConfig = GameConfig.balance
	if is_chef:
		return (
			balance.chef_footstep_radius_crouch
			if is_crouched
			else balance.chef_footstep_radius_stand
		)
	if is_crouched:
		return balance.footstep_radius_crouch
	var is_sprinting: bool = speed > (data.walk_speed + data.sprint_speed) * 0.5
	return balance.footstep_radius_sprint if is_sprinting else balance.footstep_radius_walk


func _can_step() -> bool:
	return not (_body.captivity.is_active() or _body.visual.is_lying())


func _take_step() -> void:
	# It asks the level, so it is not looked at in every frame.
	if not _body.probe.is_held_at(_body.global_position):
		return
	var is_chef: bool = _body is Chef
	gain_db = own_gain(_body)
	pitch = randf_range(LOWEST_PITCH, HIGHEST_PITCH)
	var id: StringName = SoundLibrary.CHEF_STEP if is_chef else SoundLibrary.STEP
	play(SOUNDS.find(id), reach(is_chef, _body.is_crouched, _speed, _body.data))
