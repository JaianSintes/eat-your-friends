class_name TwinSwitch
extends TaskObject
## One of the two switches (GDD §7.2): both have to be pressed almost at the same time. If the
## other one is late, the host says that they go back to the start.

const NOBODY: int = 0
const WAITING: Color = Color(1.0, 0.65, 0.1)
const DONE: Color = Color(0.3, 1.0, 0.35)
## Metres that the button goes in.
const TRAVEL: float = 0.05

## Who has pressed it, or NOBODY.
var presser_id: int = NOBODY

## Seconds left for the other one. The host counts them between the two messages that it gets.
var _left: float = INF

@onready var _interactable: Interactable = $Interactable
@onready var _button: Node3D = $Button
@onready var _light: MeshInstance3D = $Light
@onready var _button_rest: Vector3 = _button.position


func _ready() -> void:
	# There are two in the level, and each one needs its own.
	_interactable.id = "%s_%d" % [_interactable.id, number]
	_interactable.can_use = func(_id: int) -> bool: return presser_id == NOBODY and not is_completed
	_interactable.used.connect(_on_used)


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left < 0.0:
		_left = INF
		_fail()


func complete() -> void:
	super()
	_left = INF
	Lamp.light_up(_light, DONE)


func reset() -> void:
	presser_id = NOBODY
	_left = INF
	_button.position = _button_rest
	_light.material_override = null


func _on_used(player_id: int) -> void:
	presser_id = player_id
	_left = GameConfig.balance.twin_switch_window
	_button.position = _button_rest + Vector3.FORWARD * TRAVEL
	Lamp.light_up(_light, WAITING)
	for object: TaskObject in others:
		var other: TwinSwitch = object as TwinSwitch
		if other != null and other.presser_id != NOBODY:
			_finish(PackedInt32Array([other.presser_id, player_id]))
