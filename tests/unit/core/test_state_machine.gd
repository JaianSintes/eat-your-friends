class_name TestStateMachine
extends GdUnitTestSuite


class Recorder:
	extends State
	var next: StringName = &""
	var calls: Array[String] = []

	func enter() -> void:
		calls.append("enter")

	func exit() -> void:
		calls.append("exit")

	func update(_delta: float) -> StringName:
		calls.append("update")
		return next


func test_only_one_state_is_active() -> void:
	var first: Recorder = Recorder.new()
	var second: Recorder = Recorder.new()
	var machine: StateMachine = _create(first, second)
	machine.update(0.1)
	first.next = &"Second"
	machine.update(0.1)
	machine.update(0.1)
	assert_array(first.calls).is_equal(["enter", "update", "update", "exit"])
	assert_array(second.calls).is_equal(["enter", "update"])


func test_the_same_state_does_not_enter_again() -> void:
	var first: Recorder = Recorder.new()
	var machine: StateMachine = _create(first, Recorder.new())
	first.next = &"First"
	machine.update(0.1)
	assert_array(first.calls).is_equal(["enter", "update"])


func test_the_layers_have_the_names_of_the_document() -> void:
	var names: Array[String] = [
		"world_walls", "world_props", "ingredients", "chef", "interactables", "triggers"
	]
	var script: GDScript = load("res://core/utils/collision_layers.gd")
	var bits: Dictionary = script.get_script_constant_map()
	for index: int in names.size():
		var setting: String = "layer_names/3d_physics/layer_%d" % (index + 1)
		assert_str(ProjectSettings.get_setting(setting)).is_equal(names[index])
		assert_int(bits[names[index].to_upper()]).is_equal(1 << index)


func _create(first: Recorder, second: Recorder) -> StateMachine:
	var machine: StateMachine = auto_free(StateMachine.new())
	first.name = "First"
	second.name = "Second"
	machine.add_child(first)
	machine.add_child(second)
	machine.initial = first
	machine.start()
	return machine
