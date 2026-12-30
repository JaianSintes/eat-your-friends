class_name Meal
extends Node3D
## The ingredient that the chef eats, in its hands (GDD §6.4). It gets smaller with each bite, and
## at the end there is nothing left. Its place is the one of the feet of the chef.

## Seconds of a bite.
const BITE: float = 1.0
## Where the middle of the ingredient is, in the axes of the chef: in its hands and at its mouth.
const HANDS: Vector3 = Vector3(0.0, 1.3, -0.58)
const MOUTH: Vector3 = Vector3(0.0, 1.5, -0.42)
## Parts of a bite in which it is at the mouth, and in which it has lost its piece.
const ARRIVAL: float = 0.35
const BITTEN: float = 0.5
const RETURN: float = 0.6
## Times that the chef chews in a second, once it has bitten.
const CHEWS: float = 3.0
## Compared with how it is in the kitchen: whole, it would hide the face of the chef.
const SIZE: float = 0.7

## The chef is eating.
var is_active: bool = false

var _model: Node3D
var _arms: EatingArms
var _duration: float = 0.0
var _elapsed: float = 0.0


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _duration:
		stop()
		return
	_hold()
	var part: float = _part()
	position = HANDS.lerp(MOUTH, nearness())
	var bites: int = floori(_elapsed / BITE) + (1 if part >= BITTEN else 0)
	scale = Vector3.ONE * SIZE * maxf(1.0 - bites * BITE / _duration, 0.01)


## An ingredient of the match.
func start(prey: CharacterData, duration: float) -> void:
	var model: Node3D = prey.cooked_model.instantiate()
	model.scale = Vector3.ONE * prey.model_scale
	model.position.y = -prey.body_height * 0.5
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = CharacterLook.MATERIAL
		mesh.layers = RoundShadow.CHARACTERS
	start_with(model, duration)
	var animations: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	animations.play(LookMoves.MARINATE)


## If it was eating something else, it leaves it.
func start_with(model: Node3D, duration: float) -> void:
	stop()
	is_active = true
	_duration = duration
	_elapsed = 0.0
	_model = model
	add_child(_model)
	set_process(true)
	_process(0.0)


func stop() -> void:
	is_active = false
	set_process(false)
	if _model != null:
		_model.queue_free()
		_model = null
	if is_instance_valid(_arms):
		_arms.queue_free()
	_arms = null


## From 0, in its hands, to 1, at its mouth.
func nearness() -> float:
	return smoothstep(0.0, ARRIVAL, _part()) - smoothstep(RETURN, 1.0, _part())


## From 0 to 1, up and down while it has something in its mouth.
func chewing() -> float:
	return absf(sin(_elapsed * PI * CHEWS)) if _part() >= BITTEN else 0.0


## The look of the chef is made again, with another skeleton, when somebody begins or stops looking
## through its eyes: the arms go away with the old one.
func _hold() -> void:
	if not is_instance_valid(_arms):
		_arms = EatingArms.new()
		_arms.meal = self
		(get_parent() as CharacterLook).arm.get_skeleton().add_child(_arms)


## Of the bite that it is giving.
func _part() -> float:
	return fmod(_elapsed, BITE) / BITE
