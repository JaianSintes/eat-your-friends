class_name CharacterLook
extends Node3D
## What the others see of a player: its model with its animations. The origin is at the
## feet. It changes nothing of the game.

## The bones are where they go in this frame. When the match ends, once more out of the level.
signal drawn

const MATERIAL: ShaderMaterial = preload("res://entities/player_base/character_material.tres")
const ROUND_SHADOW: PackedScene = preload("res://entities/player_base/round_shadow.tscn")
## Seconds from one animation to another.
const BLEND: float = 0.15
## Seconds that it takes to believe a change of speed: the network moves the others in jerks.
const STEADY: float = 0.08
## Seconds to fall on its side or to get up.
const GET_UP: float = 0.2
## Metres in one frame. More than this is not to roll: it has been put in another place.
const LONGEST_ROLL: float = 1.5
## Metres in one frame. With less, where it goes is not clear.
const SHORTEST_ROLL: float = 0.001

## What it does, for its animation.
var moves: LookMoves
## The arm that takes what it carries.
var arm: HoldingArm
## How it crouches.
var squat: Squat
## Of the body of who plays in this machine, that moves in the physics steps and not in each
## frame. The others are seen to move.
var own_velocity: Vector3 = Vector3.ZERO
var is_own: bool = false
## The model that it has now: it can be cooked.
var worn: PackedScene

var _data: CharacterData
var _model: Node3D
var _animations: AnimationPlayer
var _shadow: RoundShadow
var _skeleton: Skeleton3D
var _limbs: LimpLimbs
var _is_seen_from_inside: bool = false
var _is_lying: bool = false
## Lying: where it goes, as an angle of the level, and how much it has turned.
var _heading: float = 0.0
var _turn: float = 0.0
## From the other posture to this one: where it was, and the seconds left.
var _from: Transform3D = Transform3D.IDENTITY
var _changing: float = 0.0
var _is_cooked: bool = false
## How fast its animation goes, and the seconds left of the change to it.
var _rate: float = 1.0
var _blending: float = 0.0
var _speed: float = 0.0
var _rise: float = 0.0
var _last_place: Vector3 = Vector3.ZERO


## Again, and it is another character from now on. `model` can be the one of who is cooked.
func start(data: CharacterData, model: PackedScene = data.model) -> void:
	_data = data
	if moves == null:
		moves = LookMoves.new()
		arm = HoldingArm.new()
		arm.look = self
		_shadow = ROUND_SHADOW.instantiate()
		add_child(_shadow)
	moves.data = data
	_shadow.fit(data.body_radius)
	_put_on(model)


func set_crouched(value: bool) -> void:
	moves.is_crouched = value
	squat.set_down(value and not _is_lying)


## On its side, for the Roll and for who has been knocked down: across its way, and it turns as
## much as it advances.
func set_lying(value: bool) -> void:
	if value and not _is_lying:
		_heading = global_rotation.y
		_turn = 0.0
	if value != _is_lying:
		_change_from_here()
	_is_lying = value
	squat.set_down(moves.is_crouched and not value)
	_place()


## Its arms and legs hang loose, and its eyes are closed.
func set_limp(value: bool) -> void:
	_limbs.set_limp(value)


func is_limp() -> bool:
	return _limbs.is_limp()


## Whether there is anything to see. The `visible` of this node says other things: whose body it
## is, and who watches.
func set_shown(value: bool) -> void:
	_model.visible = value
	_shadow.visible = value


func is_shown() -> bool:
	return _model.visible


## Whether there is a body to see in the level.
func is_drawn() -> bool:
	return is_inside_tree() and _model.visible and is_visible_in_tree()


## Its head is the camera: it is not drawn, and neither are its shadows.
func set_seen_from_inside(value: bool) -> void:
	if value == _is_seen_from_inside:
		return
	_is_seen_from_inside = value
	_put_on(worn)


## What it carries is there, in the axes of its player.
func hold(place: Vector3) -> void:
	arm.is_holding = true
	arm.place = transform.affine_inverse() * place


func let_go() -> void:
	arm.is_holding = false


## Where its eyes are, as high as the camera of the rules when it stands, and how its head is
## turned. In the axes of its player, and only right in `drawn`.
func head_pose() -> Transform3D:
	var body: Transform3D = transform * global_transform.affine_inverse()
	var eyes: Transform3D = SeenFromInside.find_eyes(_skeleton, _data)
	return (body * _skeleton.global_transform * eyes).orthonormalized()


## How the whole body is turned: only who is lying is.
func posture() -> Basis:
	return _model.transform.basis.orthonormalized()


func is_lying() -> bool:
	return _is_lying


## Each time that it is rescued, and until the end of the match (GDD §6.3).
func set_cooked() -> void:
	if not _is_cooked and _data.half_cooked_model != null:
		_is_cooked = true
		_put_on(_data.half_cooked_model)
		return
	if _is_cooked and _data.half_cooked_model == null:
		return
	_is_cooked = true
	_put_on(_data.cooked_model)


func meshes() -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for mesh: Node in _model.find_children("*", "MeshInstance3D", true, false):
		found.append(mesh as MeshInstance3D)
	return found


func is_cooked() -> bool:
	return _is_cooked


## Something that is seen once: an ability, or that it is free again.
func do_once(animation_name: StringName) -> void:
	if _animations.has_animation(animation_name):
		moves.do_once(animation_name, _animations.get_animation(animation_name).length)


func play(animation_name: StringName, rate: float = 1.0) -> void:
	if not _animations.has_animation(animation_name):
		return
	_rate = rate
	# To ask for the same one again would blend it with itself.
	if _animations.assigned_animation != animation_name:
		_animations.play(animation_name, BLEND)
		_blending = BLEND
	_set_rate()


## The engine makes the change faster or slower too, so it waits until it has ended.
func _set_rate() -> void:
	_animations.speed_scale = _rate if is_zero_approx(_blending) else 1.0


func animation() -> StringName:
	return _animations.assigned_animation


func _process(delta: float) -> void:
	var step: Vector3 = own_velocity * delta if is_own else global_position - _last_place
	_last_place = global_position
	_changing = maxf(_changing - delta, 0.0)
	_blending = maxf(_blending - delta, 0.0)
	if _is_lying:
		_roll(step)
	else:
		_place()
	if not is_visible_in_tree():
		moves.forget_once()
		return
	if is_zero_approx(delta):
		return
	var rise: float = step.y / delta
	step.y = 0.0
	# A jump to another place is not a run.
	var speed: float = minf(step.length() / delta, GameConfig.fastest_speed())
	var weight: float = 1.0 - exp(-delta / STEADY)
	_speed = lerpf(_speed, speed, weight)
	_rise = lerpf(_rise, rise, weight)
	_animate(delta)


## The body looks where its player looks, but it rolls where it goes.
func _roll(step: Vector3) -> void:
	step.y = 0.0
	var metres: float = step.length()
	if metres > SHORTEST_ROLL and metres < LONGEST_ROLL:
		_heading = atan2(-step.x, -step.z)
		_turn += metres / _data.body_radius
	_place()


func _animate(delta: float) -> void:
	if is_limp():
		moves.forget_once()
		play(LookMoves.IDLE, 0.0)
		return
	moves.is_rolling = _is_lying
	moves.advance(delta, _speed, _rise)
	squat.is_walking = LookMoves.STEPS.has(moves.animation)
	if moves.is_bored():
		var reaction: StringName = LookMoves.REACTIONS.pick_random()
		do_once(reaction)
	if not _animations.has_animation(moves.animation):
		moves.choose_plain(_speed)
	play(moves.animation, moves.rate)


## Little by little, from the posture of now to the next one.
func _change_from_here() -> void:
	_from = _model.transform
	_changing = GET_UP


func _put_on(scene: PackedScene) -> void:
	worn = scene
	var was_shown: bool = _model == null or _model.visible
	var was_limp: bool = _limbs != null and _limbs.is_limp()
	if _model != null:
		# It goes on with what it has in its hand.
		_skeleton.remove_child(arm)
		remove_child(_model)
		_model.queue_free()
	_model = scene.instantiate()
	_skeleton = _model.find_children("*", "Skeleton3D", true, false)[0]
	_skeleton.skeleton_updated.connect(drawn.emit)
	squat = Squat.new()
	squat.pose = _data.squat
	_skeleton.add_child(squat)
	squat.set_down(moves.is_crouched and not _is_lying)
	_skeleton.add_child(arm)
	_limbs = LimpLimbs.new()
	_skeleton.add_child(_limbs)
	_animations = _model.find_children("*", "AnimationPlayer", true, false)[0]
	for mesh: MeshInstance3D in meshes():
		mesh.material_override = MATERIAL
		mesh.layers = RoundShadow.CHARACTERS
		if _is_seen_from_inside:
			mesh.mesh = SeenFromInside.create(mesh, _skeleton)
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_model.visible = was_shown
	add_child(_model)
	_limbs.set_limp(was_limp)
	_place()


func _place() -> void:
	var turned: Basis = Basis.IDENTITY
	if _is_lying:
		turned = Basis(Vector3.UP, _heading - global_rotation.y)
		turned *= Basis(Vector3.RIGHT, -_turn) * Basis(Vector3.BACK, PI * 0.5)
	# Lying, it is as long as it was tall.
	var half: float = _data.body_height * 0.5
	var middle: float = _data.body_radius if _is_lying else half
	var place: Transform3D = Transform3D(turned, Vector3.UP * middle - turned * Vector3.UP * half)
	_model.transform = place * Transform3D(Basis.from_scale(Vector3.ONE * _data.model_scale))
	if _changing > 0.0:
		_model.transform = _from.interpolate_with(_model.transform, 1.0 - _changing / GET_UP)
