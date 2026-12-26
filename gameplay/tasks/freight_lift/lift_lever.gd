class_name LiftLever
extends TaskObject
## The lever of the freight lift (GDD §7.2): the hatch is open while an ingredient holds it.

const NOBODY: int = 0
const ANGLE: float = 0.9

var _was_held: bool = false

@onready var _interactable: Interactable = $Interactable
@onready var _handle: Node3D = $Handle


func _ready() -> void:
	# It never ends by itself.
	_interactable.hold_time = INF
	_interactable.can_use = func(_player_id: int) -> bool: return not is_completed


func _process(_delta: float) -> void:
	var is_held: bool = is_completed or holder() != NOBODY
	_handle.rotation.x = ANGLE if is_held else -ANGLE
	if is_held != _was_held:
		_was_held = is_held
		_play(SoundLibrary.LEVER)


## Who holds it, as the host says, or NOBODY.
func holder() -> int:
	return NOBODY if _interactable.users.is_empty() else _interactable.users[0]
