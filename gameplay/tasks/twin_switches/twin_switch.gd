class_name TwinSwitch
extends TaskObject
## One of the two switches (GDD §7.2): both have to be pressed almost at the same time. If the
## other one is late, the host says that they go back to the start.

const WAITING: Color = Color(1.0, 0.65, 0.1)
const DONE: Color = Color(0.3, 1.0, 0.35)
## Metres that the button goes in.
const TRAVEL: float = 0.05

## What this machine knows. The one of the host decides.
var press: SwitchPress = SwitchPress.new()

@onready var _interactable: Interactable = $Interactable
@onready var _button: Node3D = $Button
@onready var _light: MeshInstance3D = $Light
@onready var _button_rest: Vector3 = _button.position


func _ready() -> void:
	# There are two in the level, and each one needs its own.
	_interactable.id = "%s_%d" % [_interactable.id, number]
	_interactable.can_use = func(_id: int) -> bool:
		return not press.is_pressed() and not is_completed
	_interactable.used.connect(_on_used)


func _physics_process(delta: float) -> void:
	if press.advance(delta):
		_fail()


func complete() -> void:
	super()
	press.stop_waiting()
	Lamp.light_up(_light, DONE)


func reset() -> void:
	_play(SoundLibrary.SWITCH_RESET)
	press.clear()
	_button.position = _button_rest
	_light.material_override = null


func _on_used(player_id: int) -> void:
	press.press(player_id, GameConfig.balance.twin_switch_window)
	_button.position = _button_rest + Vector3.FORWARD * TRAVEL
	Lamp.light_up(_light, WAITING)
	_play(SoundLibrary.SWITCH)
	for object: TaskObject in others:
		var other: TwinSwitch = object as TwinSwitch
		if other != null and other.press.is_pressed():
			_finish(PackedInt32Array([other.press.presser_id, player_id]))
