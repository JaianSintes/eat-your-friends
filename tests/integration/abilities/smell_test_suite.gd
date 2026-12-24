class_name SmellTestSuite
extends MovingAbilityTestSuite
## The chef and a mushroom, each one in its machine, and what everybody hears of the smell.

const NEAR: Vector3 = Vector3(8.0, 0.0, 0.0)
const SOON: int = 12

## Of all the machines.
var _started: int = 0
var _revealed: Array[Array] = []


func before_test() -> void:
	super()
	_started = 0
	_revealed.clear()
	EventBus.smell_started.connect(_note_started)
	EventBus.smell_revealed.connect(_note_revealed)


func after_test() -> void:
	EventBus.smell_started.disconnect(_note_started)
	EventBus.smell_revealed.disconnect(_note_revealed)
	super()


## The key of the chef.
func _smell(sessions: Array[Node], user: int) -> void:
	_services(sessions[user]).smell.press()


## The rest of its time.
func _finish_smelling(sessions: Array[Node]) -> void:
	_services(sessions[0]).smell._physics_process(GameConfig.balance.smell_channel_time)
	await _wait(SOON)


func _smelling(sessions: Array[Node]) -> Array[bool]:
	var smelling: Array[bool] = []
	for session: Node in sessions:
		smelling.append(_services(session).smell.is_smelling())
	return smelling


func _set_phase(sessions: Array[Node], phase: int) -> void:
	for session: Node in sessions:
		for body: PlayerBase in _bodies[session].values():
			if body is Chef:
				(body as Chef).hunger_phase = phase


func _note_started() -> void:
	_started += 1


func _note_revealed(player_ids: PackedInt32Array) -> void:
	_revealed.append(Array(player_ids))
