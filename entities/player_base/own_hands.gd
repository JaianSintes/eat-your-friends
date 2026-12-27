class_name OwnHands
extends Node3D
## The hands that each player sees of itself (B4-D12): nobody else sees them. They do the same as
## the body that the others see, with their own animations. The origin is the camera.

const MATERIAL: ShaderMaterial = preload("res://entities/player_base/hands_material.tres")
## Only of the hands: the fuse goes in the right one.
const HOLD: StringName = &"hold"
## The ones that look the same from the eyes.
const SAME: Dictionary[StringName, StringName] = {
	LookMoves.CROUCH: LookMoves.IDLE,
	LookMoves.CROUCH_WALK: LookMoves.WALK,
}

var _body: PlayerBase
var _animations: AnimationPlayer
## Seconds left of the change to its animation.
var _blending: float = 0.0


## Only for the local player.
func start(body: PlayerBase) -> void:
	_body = body
	var model: Node3D = body.data.hands.instantiate()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = MATERIAL
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_animations = model.find_children("*", "AnimationPlayer", true, false)[0]
	add_child(model)
	# Nobody sees that body in this machine, and what it would do is for the hands.
	body.visual.set_process(false)
	set_process(true)


func animation() -> StringName:
	return _animations.assigned_animation


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	visible = not _body.is_disguised
	var moves: LookMoves = _body.visual.moves
	if not is_visible_in_tree():
		moves.forget_once()
		return
	_blending = maxf(_blending - delta, 0.0)
	Gestures.show(_body)
	moves.is_rolling = _body.visual.is_lying()
	var speed: float = Vector2(_body.velocity.x, _body.velocity.z).length()
	moves.advance(delta, speed, _body.velocity.y)
	if not _animations.has_animation(_find_same(moves)):
		moves.choose_plain(speed)
	if _body.interactor.is_carrying_item and not _body.captivity.is_active():
		_play(HOLD, 1.0)
	else:
		_play(_find_same(moves), moves.rate)


func _find_same(moves: LookMoves) -> StringName:
	return SAME.get(moves.animation, moves.animation)


func _play(animation_name: StringName, rate: float) -> void:
	if _animations.assigned_animation != animation_name:
		_animations.play(animation_name, CharacterLook.BLEND)
		_blending = CharacterLook.BLEND
	# As in CharacterLook: the engine makes the change faster or slower too.
	_animations.speed_scale = rate if is_zero_approx(_blending) else 1.0
