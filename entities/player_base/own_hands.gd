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

## It has the fuse in its hand, which says it.
var is_holding: bool = false

var _body: PlayerBase
var _animations: AnimationPlayer


## Only for the local player.
func start(body: PlayerBase) -> void:
	_body = body
	var model: Node3D = body.data.hands.instantiate()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = MATERIAL
		mesh.layers = RoundShadow.CHARACTERS
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_animations = model.find_children("*", "AnimationPlayer", true, false)[0]
	add_child(model)
	set_process(true)


func animation() -> StringName:
	return _animations.assigned_animation


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	visible = not _body.is_disguised
	if not is_visible_in_tree():
		return
	Gestures.show(_body)
	var moves: LookMoves = _body.visual.moves
	moves.is_rolling = _body.visual.is_lying()
	var speed: Vector3 = _body.velocity
	moves.advance(delta, Vector2(speed.x, speed.z).length(), speed.y)
	_play(_choose(moves), moves.rate)


func _choose(moves: LookMoves) -> StringName:
	if is_holding and not _body.captivity.is_active():
		return HOLD
	var found: StringName = SAME.get(moves.animation, moves.animation)
	# The chef does not jump: it has nothing to do when it lands.
	return found if _animations.has_animation(found) else LookMoves.IDLE


func _play(animation_name: StringName, rate: float) -> void:
	_animations.speed_scale = rate
	if _animations.assigned_animation != animation_name:
		_animations.play(animation_name, CharacterLook.BLEND * rate)
