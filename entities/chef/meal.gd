class_name Meal
extends Node3D
## The ingredient that the chef eats, in its hands (GDD §6.4). It gets smaller with each bite, and
## at the end there is nothing left. Its place is the one of the feet of the chef.

## Seconds of a bite, as long as the animation of the chef.
const BITE: float = 1.0
## Where the middle of the ingredient is, in the axes of the chef: in its hands and at its mouth.
const HANDS: Vector3 = Vector3(0.0, 1.3, -0.58)
const MOUTH: Vector3 = Vector3(0.0, 1.5, -0.42)
## Parts of a bite in which it is at the mouth, and in which it has lost its piece.
const ARRIVAL: float = 0.35
const BITTEN: float = 0.5
const RETURN: float = 0.6
## Compared with how it is in the kitchen: whole, it would hide the face of the chef.
const SIZE: float = 0.7

## The chef is eating.
var is_active: bool = false

var _model: Node3D
var _duration: float = 0.0
var _elapsed: float = 0.0


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _duration:
		stop()
		return
	var part: float = fmod(_elapsed, BITE) / BITE
	var near: float = smoothstep(0.0, ARRIVAL, part) - smoothstep(RETURN, 1.0, part)
	position = HANDS.lerp(MOUTH, near)
	var bites: int = floori(_elapsed / BITE) + (1 if part >= BITTEN else 0)
	scale = Vector3.ONE * SIZE * maxf(1.0 - bites * BITE / _duration, 0.01)


## If it was eating somebody else, it leaves it.
func start(prey: CharacterData, duration: float) -> void:
	stop()
	is_active = true
	_duration = duration
	_elapsed = 0.0
	_model = prey.cooked_model.instantiate()
	_model.scale = Vector3.ONE * prey.model_scale
	_model.position.y = -prey.body_height * 0.5
	for mesh: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = CharacterLook.MATERIAL
		mesh.layers = RoundShadow.CHARACTERS
	add_child(_model)
	var animations: AnimationPlayer = _model.find_children("*", "AnimationPlayer", true, false)[0]
	animations.play(LookMoves.MARINATE)
	set_process(true)
	_process(0.0)


func stop() -> void:
	is_active = false
	set_process(false)
	if _model != null:
		_model.queue_free()
		_model = null
