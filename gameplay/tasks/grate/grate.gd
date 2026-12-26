class_name Grate
extends TaskObject
## The rusty grate (GDD §7.2): one player at a time saws it, and what is done stays done. Its
## bars go away as it advances.

var _saw: PlacedSound = PlacedSound.new()

@onready var _interactable: Interactable = $Interactable
@onready var _bars: Node3D = $Bars


func _ready() -> void:
	_interactable.hold_time = GameConfig.balance.grate_total_time
	_interactable.can_use = func(_player_id: int) -> bool: return not is_completed
	_interactable.used.connect(_on_used)
	_interactable.kept.connect(_on_kept)
	add_child(_saw)


## The sound of sawing goes on while somebody does it.
func _process(_delta: float) -> void:
	var is_sawing: bool = not is_completed and not _interactable.users.is_empty()
	if is_sawing and not _saw.is_sounding():
		_saw.play(SOUNDS.find(SoundLibrary.SAW), GameConfig.balance.grate_noise_radius)
	elif not is_sawing and _saw.is_sounding():
		_saw.stop()


func complete() -> void:
	super()
	_show_progress(1.0)


func _on_used(player_id: int) -> void:
	_finish(PackedInt32Array([player_id]))


func _on_kept(seconds: float) -> void:
	var progress: float = clampf(seconds / _interactable.hold_time, 0.0, 1.0)
	_show_progress(progress)
	_advance(progress)


func _show_progress(progress: float) -> void:
	for index: int in _bars.get_child_count():
		var bar: Node3D = _bars.get_child(index)
		bar.visible = progress * _bars.get_child_count() < index + 1.0
