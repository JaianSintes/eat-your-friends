class_name Footsteps
extends PlacedSound
## The steps of a player, in every machine: each one finds them in how that body moves. How far
## they are heard is a rule of the game (GDD §9).

const SOUNDS: SoundLibrary = preload(SoundLibrary.PATH)
## Metres between two steps, of a body as big as its model.
const STRIDE: float = 1.6
const CROUCHED_STRIDE: float = 0.9
## Metres in one frame: who sprints, in a machine with ten frames per second. More than this is
## not to walk.
const LONGEST: float = 0.6
## Seconds that it takes to believe a change of speed: the network moves the others in jerks.
const STEADY: float = 0.08
## Metres per second. Slower than this, it stands.
const SLOWEST: float = 0.3
## Seconds standing until what it had walked is forgotten. To go on in silence with stops like this
## is slower than to crouch.
const REST: float = 0.7
## The own ones are at the ears, and they would cover the ones of the others. For who watches
## that player, they are the own ones too.
const OWN_DB: float = -14.0
## Not all the steps are the same.
const LOWEST_PITCH: float = 0.92
const HIGHEST_PITCH: float = 1.08

var _body: PlayerBase
var _last_place: Vector3 = Vector3.ZERO
## Share of a step that it has already walked, and how much of it crouched and sprinting.
var _done: float = 0.0
var _done_crouched: float = 0.0
var _done_sprinting: float = 0.0
var _speed: float = 0.0
var _is_falling: bool = false
var _standing_for: float = 0.0


func _ready() -> void:
	super()
	is_frequent = true
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	var step: Vector3 = global_position - _last_place
	_last_place = global_position
	var has_bounced: bool = _has_bounced(step.y)
	step.y = 0.0
	var metres: float = step.length()
	if metres > LONGEST or not _can_step():
		start_again()
		return
	_speed = lerpf(_speed, metres / delta, 1.0 - exp(-delta / STEADY))
	if _speed < SLOWEST:
		# What it has walked still counts for a while: to stop again and again is not a way to
		# be silent.
		_standing_for += delta
		if _standing_for >= REST:
			_forget_step()
		return
	_standing_for = 0.0
	var stride: float = CROUCHED_STRIDE if _body.is_crouched else STRIDE
	var share: float = metres / (stride * _body.data.model_scale)
	_done += share
	if _body.is_crouched:
		_done_crouched += share
	elif _speed > (_body.data.walk_speed + _body.data.sprint_speed) * 0.5:
		_done_sprinting += share
	# In the air it waits for the floor.
	if _done >= 1.0 and (has_bounced or _is_on_floor()):
		_take_step()
		_forget_step()


func start(body: PlayerBase) -> void:
	_body = body
	start_again()
	set_physics_process(true)


## It has been put in another place, near or far: it has not walked there.
func start_again() -> void:
	_forget_step()
	_last_place = global_position
	_speed = 0.0
	_is_falling = false


## Decibels for what that body does, for who hears it here.
static func own_gain(body: PlayerBase) -> float:
	var listener: Camera3D = body.get_viewport().get_camera_3d()
	return OWN_DB if listener != null and body.is_ancestor_of(listener) else 0.0


## Metres that a step reaches.
static func reach(is_chef: bool, is_crouched: bool, is_sprinting: bool) -> float:
	var balance: BalanceConfig = GameConfig.balance
	if is_chef:
		return (
			balance.chef_footstep_radius_crouch
			if is_crouched
			else balance.chef_footstep_radius_stand
		)
	if is_crouched:
		return balance.footstep_radius_crouch
	return balance.footstep_radius_sprint if is_sprinting else balance.footstep_radius_walk


func _can_step() -> bool:
	return not (_body.captivity.is_active() or _body.visual.is_lying())


func _forget_step() -> void:
	_done = 0.0
	_done_crouched = 0.0
	_done_sprinting = 0.0


## Who jumps as soon as it lands touches the floor for one instant, that is not always sent nor
## drawn. To go up after falling says it too, in every machine.
func _has_bounced(rise: float) -> bool:
	if is_zero_approx(rise):
		return false
	var was_falling: bool = _is_falling
	_is_falling = rise < 0.0
	return was_falling and not _is_falling


## It asks the level, so it is not looked at in every frame.
func _is_on_floor() -> bool:
	return _body.probe.is_held_at(_body.global_position)


## It is only quiet if all of it was walked crouched: otherwise, who changes its posture again and
## again would be fast and quiet. To slow down only when the foot goes down does not help either.
func _take_step() -> void:
	var is_chef: bool = Chef.is_seen_as(_body)
	var is_crouched: bool = is_equal_approx(_done_crouched, _done)
	var is_sprinting: bool = _done_sprinting > _done * 0.5
	gain_db = own_gain(_body)
	pitch = randf_range(LOWEST_PITCH, HIGHEST_PITCH)
	var id: StringName = SoundLibrary.CHEF_STEP if is_chef else SoundLibrary.STEP
	play(SOUNDS.find(id), reach(is_chef, is_crouched, is_sprinting))
