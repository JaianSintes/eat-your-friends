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


## If the client ran faster before the host allowed it, it would be corrected.
func test_the_host_allows_the_new_speed_before_the_chef_uses_it() -> void:
	var sessions: Array[Node] = await _create_match(2)
	_link(sessions[0])._physics_process(GameConfig.balance.hunger_phase_start[2])
	assert_int(_chefs[sessions[0]].hunger_phase).is_equal(2)
	assert_int(_chefs[sessions[1]].hunger_phase).is_equal(0)
	assert_float(_chefs[sessions[0]].allowed_speed(false)).is_equal(
		GameConfig.balance.chef_speed_by_phase[2]
	)


func test_wrong_messages_change_nothing() -> void:
	var sessions: Array[Node] = await _create_match(1)
	var link: HungerLink = _link(sessions[0])
	var lines: CaptureTestSuite.Lines = CaptureTestSuite.Lines.new()
	OS.add_logger(lines)
	for phase: int in [-1, 3]:
		link.notify_hunger_phase(phase)
		assert_str(lines.text).contains("ignored the hunger %d" % phase)
	lines.text = ""
	link.finish()
	link.notify_hunger_phase(3)
	link.notify_hunger_phase(1)
	OS.remove_logger(lines)
	assert_str(lines.text).is_empty()
	assert_array(_phases).is_empty()
	assert_int(_chefs[sessions[0]].hunger_phase).is_equal(0)


func test_a_match_without_a_chef_has_no_problem() -> void:
	var sessions: Array[Node] = await _create_match(1)
	_link(sessions[0]).begin(func() -> Chef: return null)
	_link(sessions[0]).set_physics_process(false)
	await _pass_time(sessions, 0.1)
	assert_array(_phases).is_equal([&"peckish"])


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
