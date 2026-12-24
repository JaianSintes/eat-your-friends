class_name MatchController
extends StateMachine
## Phases of the match (GDD §3.2), one node for each. The host decides when they change, and
## every machine follows the same ones.

const PLAYING: StringName = &"Playing"
const EXIT_OPEN: StringName = &"ExitOpen"
const EXIT_CLOSED: StringName = &"ExitClosed"
const LAST_SURVIVOR: StringName = &"LastSurvivor"
const FINISHED: StringName = &"Finished"


func _ready() -> void:
	changed.connect(_on_changed)
	EventBus.exit_opened.connect(_follow.bind(PLAYING, EXIT_OPEN).unbind(1))
	EventBus.exit_closed.connect(_follow.bind(EXIT_OPEN, EXIT_CLOSED))
	start()


## Identifier of the current phase, as in the GDD.
func phase() -> StringName:
	return _id_of(current.name)


## The exit does not decide the phase in the last ones (GDD §3.2).
func _follow(previous: StringName, next: StringName) -> void:
	if current.name == previous:
		change_to(next)


func _on_changed(previous: StringName, next: StringName) -> void:
	print("[match] %s" % _id_of(next))
	EventBus.match_phase_changed.emit(_id_of(previous), _id_of(next))


func _id_of(state_name: StringName) -> StringName:
	return StringName(String(state_name).to_snake_case())
