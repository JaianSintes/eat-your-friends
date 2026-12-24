class_name Smell
extends Node
## Component of the chef, in every machine (GDD §5.3): it stands still while it smells, and an
## inhalation warns who is around. SmellLink decides when it starts and what it finds.

## Provisional, until the sounds of M6: it breathes in, more and more.
const NOTES: Array[float] = [330.0, 370.0, 415.0, 466.0, 523.0, 587.0, 659.0, 740.0]
const BUS: StringName = &"SFX"
## The filter of the engine for far sounds is off with this frequency.
const NO_FILTER_HZ: float = 20500.0

var body: Chef
var link: SmellLink
## From its start until its end, in this machine.
var is_active: bool = false

var _stillness: Stillness = Stillness.new()
var _sound: AudioStreamPlayer3D = AudioStreamPlayer3D.new()


func _ready() -> void:
	set_physics_process(false)
	_sound.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	_sound.attenuation_filter_cutoff_hz = NO_FILTER_HZ
	_sound.volume_db = Attenuation.SILENCE_DB
	_sound.bus = BUS
	_sound.stream = Tone.create(NOTES, GameConfig.balance.smell_channel_time / NOTES.size())
	body.head().add_child(_sound)


## Who listens can come closer, or go behind a wall, while it sounds.
func _physics_process(_delta: float) -> void:
	_update_volume()


func start() -> void:
	is_active = true
	_stillness.start()
	_update_volume()
	_sound.play()
	set_physics_process(true)
	if body.is_local:
		body.enter_state(&"Smelling")


func finish() -> void:
	is_active = false
	set_physics_process(false)
	_sound.stop()


## Only for the chef, in each physics step of the state Smelling. False when it is over.
func move(delta: float) -> bool:
	body.glide(Vector3.ZERO, delta)
	return is_active and not _stillness.is_broken_by(body.intent)


## Only for the chef: it does not stand still any more.
func leave() -> void:
	if is_active:
		link.stop()


## Only on the host, in each physics step.
func has_moved(delta: float) -> bool:
	return _stillness.has_left(body.sync.latest_place(), delta)


func volume_at(ear: Vector3) -> float:
	var nose: Vector3 = body.head().global_position
	var radius: float = SmellReach.sound_radius(body.get_world_3d(), nose, ear, body.hunger_phase)
	return Attenuation.volume_db(nose.distance_to(ear), 0.0, radius)


func _update_volume() -> void:
	var listener: Camera3D = get_viewport().get_camera_3d()
	if listener != null:
		_sound.volume_db = volume_at(listener.global_position)
