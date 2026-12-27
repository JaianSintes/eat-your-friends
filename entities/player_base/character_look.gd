class_name CharacterLook
extends Node3D
## What the others see of a player: its model with its animations or, until it has one (M6), a
## capsule. The origin is at the feet. It changes nothing of the game.

const MATERIAL: ShaderMaterial = preload("res://entities/player_base/character_material.tres")
const ROUND_SHADOW: PackedScene = preload("res://entities/player_base/round_shadow.tscn")
## Of who has been rescued and has no cooked model yet.
const COOKED_COLOUR: Color = Color(0.85, 0.5, 0.15)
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

var _data: CharacterData
var _model: Node3D
var _animations: AnimationPlayer
var _shadow: RoundShadow
## Null for a capsule.
var _limbs: LimpLimbs
## Of the capsule and of the models from its origin to the middle of the body.
var _origin_to_middle: float = 0.0
var _height: float = 0.0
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


func start(data: CharacterData) -> void:
	_data = data
	moves = LookMoves.new(data)
	_height = data.body_height
	_shadow = ROUND_SHADOW.instantiate()
	_shadow.fit(data.body_radius)
	add_child(_shadow)
	_put_on(data.model)


## Height of the body in its current posture.
func set_height(height: float) -> void:
	if not is_equal_approx(height, _height) and not _is_lying:
		_change_from_here()
	_height = height
	moves.is_crouched = height < _data.body_height
	_place()


## On its side, for the Roll and for who has been knocked down: across its way, and it turns as
## much as it advances.
func set_lying(value: bool) -> void:
	if value and not _is_lying:
		_heading = global_rotation.y
		_turn = 0.0
	if value != _is_lying:
		_change_from_here()
	_is_lying = value
	_place()


## Its arms and legs hang loose, and its eyes are closed.
func set_limp(value: bool) -> void:
	if _limbs != null:
		_limbs.set_limp(value)


func is_limp() -> bool:
	return _limbs != null and _limbs.is_limp()


## Whether there is anything to see. The `visible` of this node says other things: whose body it
## is, and who watches.
func set_shown(value: bool) -> void:
	_model.visible = value
	_shadow.visible = value


func is_shown() -> bool:
	return _model.visible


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
	if _data.cooked_model != null:
		_put_on(_data.cooked_model)
		return
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = COOKED_COLOUR
	for mesh: MeshInstance3D in meshes():
		mesh.material_override = material


func meshes() -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	if _model is MeshInstance3D:
		found.append(_model)
	for mesh: Node in _model.find_children("*", "MeshInstance3D", true, false):
		found.append(mesh as MeshInstance3D)
	return found


func is_cooked() -> bool:
	return _is_cooked


## Something that is seen once: an ability, or that it is free again.
func do_once(animation_name: StringName) -> void:
	if _animations != null and _animations.has_animation(animation_name):
		moves.do_once(animation_name, _animations.get_animation(animation_name).length)


func play(animation_name: StringName, rate: float = 1.0) -> void:
	if _animations == null or not _animations.has_animation(animation_name):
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
	return _animations.assigned_animation if _animations != null else &""


func _process(delta: float) -> void:
	var step: Vector3 = global_position - _last_place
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
	if moves.is_bored():
		var reaction: StringName = LookMoves.REACTIONS.pick_random()
		do_once(reaction)
	if _animations != null and not _animations.has_animation(moves.animation):
		moves.choose_plain(_speed)
	play(moves.animation, moves.rate)


## Little by little, from the posture of now to the next one.
func _change_from_here() -> void:
	_from = _model.transform
	_changing = GET_UP


func _put_on(scene: PackedScene) -> void:
	var was_shown: bool = _model == null or _model.visible
	if _model != null:
		remove_child(_model)
		_model.queue_free()
	_model = scene.instantiate() if scene != null else _create_capsule()
	_origin_to_middle = 0.5 if scene != null else 0.0
	_animations = null
	_limbs = null
	if scene != null:
		_limbs = LimpLimbs.new()
		_model.find_children("*", "Skeleton3D", true, false)[0].add_child(_limbs)
		_animations = _model.find_children("*", "AnimationPlayer", true, false)[0]
		for mesh: MeshInstance3D in meshes():
			mesh.material_override = MATERIAL
	for mesh: MeshInstance3D in meshes():
		mesh.layers = RoundShadow.CHARACTERS
	_model.visible = was_shown
	add_child(_model)
	_place()


func _create_capsule() -> MeshInstance3D:
	var capsule: CapsuleMesh = CapsuleMesh.new()
	capsule.radius = _data.body_radius
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = capsule
	return instance


func _place() -> void:
	# Lying, it is as long as it was tall.
	var length: float = _data.body_height if _is_lying else _height
	var stretch: float = 1.0
	if _model is MeshInstance3D:
		((_model as MeshInstance3D).mesh as CapsuleMesh).height = length
	else:
		stretch = length / _data.body_height
	var to_middle: float = length * _origin_to_middle
	var posture: Basis = Basis.IDENTITY
	if _is_lying:
		posture = Basis(Vector3.UP, _heading - global_rotation.y)
		posture *= Basis(Vector3.RIGHT, -_turn) * Basis(Vector3.BACK, PI * 0.5)
	var middle: float = _data.body_radius if _is_lying else length * 0.5
	var place: Transform3D = Transform3D(
		posture * Basis.from_scale(Vector3(1.0, stretch, 1.0)),
		Vector3.UP * middle - posture * Vector3.UP * to_middle
	)
	_model.transform = place
	if _changing > 0.0:
		_model.transform = _from.interpolate_with(place, 1.0 - _changing / GET_UP)
