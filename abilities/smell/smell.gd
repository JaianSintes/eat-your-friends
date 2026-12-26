class_name Smell
extends Node
## Component of the chef, in every machine (GDD §5.3): it stands still while it smells, and an
## inhalation warns who is around. SmellLink decides when it starts and what it finds.

## Provisional, until the sounds of M6: it breathes in, more and more.
const NOTES: Array[float] = [330.0, 370.0, 415.0, 466.0, 523.0, 587.0, 659.0, 740.0]

var body: Chef
var link: SmellLink
## From its start until its end, in this machine.
var is_active: bool = false

var _stillness: Stillness = Stillness.new()
var _sound: PlacedSound = PlacedSound.new()
var _breath: AudioStream


func _ready() -> void:
	_breath = Tone.create(NOTES, GameConfig.balance.smell_channel_time / NOTES.size())
	body.head().add_child(_sound)


func start() -> void:
	is_active = true
	_stillness.start()
	_sound.play(
		_breath,
		SmellReach.sound_radius(body.hunger_phase),
		SmellReach.wall_sound_radius(body.hunger_phase)
	)
	if body.is_local:
		body.enter_state(&"Smelling")


func finish() -> void:
	is_active = false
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
