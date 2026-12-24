class_name MatchController
extends StateMachine
## Phases of the match (GDD §3.2), one node for each. The host decides when they change, and
## every machine follows the same ones.

const PLAYING: StringName = &"Playing"
const FINISHED: StringName = &"Finished"


func _ready() -> void:
	changed.connect(_on_changed)
	start()


## Identifier of the current phase, as in the GDD.
func phase() -> StringName:
	return _id_of(current.name)


func _on_changed(previous: StringName, next: StringName) -> void:
	print("[match] %s" % _id_of(next))
	EventBus.match_phase_changed.emit(_id_of(previous), _id_of(next))


func _id_of(state_name: StringName) -> StringName:
	return StringName(String(state_name).to_snake_case())
