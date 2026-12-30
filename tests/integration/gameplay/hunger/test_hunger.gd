class_name TestHunger
extends SessionTestSuite
## Everybody knows each phase of the hunger, and the chef runs with it (GDD §5.4).

const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")

## In all the machines.
var _phases: Array[StringName] = []
var _chefs: Dictionary[Node, Chef] = {}


func before_test() -> void:
	super()
	_phases.clear()
	_chefs.clear()
	EventBus.hunger_phase_changed.connect(_note)


func after_test() -> void:
	EventBus.hunger_phase_changed.disconnect(_note)
	super()


func test_everybody_hears_each_phase_once() -> void:
	var sessions: Array[Node] = await _create_match(3)
	var starts: PackedFloat64Array = GameConfig.balance.hunger_phase_start
	await _pass_time(sessions, 0.1)
	assert_array(_phases).is_equal([&"peckish", &"peckish", &"peckish"])
	await _pass_time(sessions, starts[1])
	assert_array(_phases.slice(3)).is_equal([&"hungry", &"hungry", &"hungry"])
	await _pass_time(sessions, starts[2] - starts[1])
	assert_array(_phases.slice(6)).is_equal([&"ravenous", &"ravenous", &"ravenous"])
	for session: Node in sessions:
		assert_float(_chefs[session].walk_speed()).is_equal(
			GameConfig.balance.chef_speed_by_phase[2]
		)


func _create_match(count: int) -> Array[Node]:
	var sessions: Array[Node] = await _create_sessions(count)
	for session: Node in sessions:
		var chef: Chef = CHEF.instantiate()
		session.add_child(chef)
		chef.set_physics_process(false)
		_chefs[session] = chef
		_link(session).begin(func() -> Chef: return chef)
		_link(session).set_physics_process(false)
	return sessions


func _pass_time(sessions: Array[Node], seconds: float) -> void:
	_link(sessions[0])._physics_process(seconds)
	for _index: int in 6:
		await get_tree().physics_frame


func _link(session: Node) -> HungerLink:
	var services: MatchServices = session.get("services")
	return services.hunger


func _note(phase: StringName) -> void:
	_phases.append(phase)
