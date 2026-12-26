class_name TestTaskSounds
extends TaskTestSuite
## Every machine hears the tasks, from their place (GDD §11.2).

const SOUNDS: SoundLibrary = preload(SoundLibrary.PATH)
const PLACE: Vector3 = Vector3(0.0, 0.0, -1.0)

var _heard: Array[AudioStream] = []
var _places: Array[Vector3] = []


func before_test() -> void:
	super()
	_heard.clear()
	_places.clear()


func test_the_saw_is_heard_while_somebody_saws() -> void:
	var sessions: Array[Node] = await _create_match(2, {TaskDraw.GRATE: [PLACE]})
	var grate: Interactable = _object(sessions[1], &"grate")
	assert_bool(_is_heard(sessions[0], SoundLibrary.SAW)).is_false()
	_press(sessions[1], grate)
	await _wait_for_the_host()
	for session: Node in sessions:
		assert_bool(_is_heard(session, SoundLibrary.SAW)).is_true()
	var saw: PlacedSound = _find(sessions[0], SoundLibrary.SAW)
	assert_float(saw.radius).is_equal(GameConfig.balance.grate_noise_radius)
	assert_vector(saw.global_position).is_equal(PLACE)
	_release(sessions[1])
	await _wait_for_the_host()
	for session: Node in sessions:
		assert_bool(_is_heard(session, SoundLibrary.SAW)).is_false()


## The host does not say any more that who saws lets go.
func test_the_saw_stops_when_the_match_ends() -> void:
	var sessions: Array[Node] = await _create_match(2, {TaskDraw.GRATE: [PLACE]})
	_press(sessions[1], _object(sessions[1], &"grate"))
	await _wait_for_the_host()
	for session: Node in sessions:
		assert_bool(_is_heard(session, SoundLibrary.SAW)).is_true()
		var interaction: InteractionLink = session.get("interaction")
		interaction.finish()
	await _wait_for_the_host()
	for session: Node in sessions:
		assert_bool(_is_heard(session, SoundLibrary.SAW)).is_false()


## The panel does it, and not the fuse too.
func test_the_fuse_in_its_panel_sounds_once() -> void:
	var panel: Vector3 = Vector3(1.0, 0.0, -1.0)
	var sessions: Array[Node] = await _create_match(
		2, {TaskDraw.FUSE_ITEM: [PLACE], TaskDraw.FUSE_PANEL: [panel]}
	)
	get_tree().node_added.connect(_on_node_added)
	_tasks(sessions[1]).notify_task_completed(TaskBoard.FUSE, [1])
	await get_tree().process_frame
	get_tree().node_added.disconnect(_on_node_added)
	assert_array(_heard).is_equal([SOUNDS.find(SoundLibrary.TASK_DONE)])
	assert_vector(_places[0]).is_equal(panel)


func test_a_completed_task_is_heard_from_its_place() -> void:
	var sessions: Array[Node] = await _create_match(2, {TaskDraw.GRATE: [PLACE]})
	_tasks(sessions[1]).notify_task_completed(&"grate", [1])
	assert_bool(_is_heard(sessions[0], SoundLibrary.TASK_DONE)).is_false()
	var done: PlacedSound = _find(sessions[1], SoundLibrary.TASK_DONE)
	assert_vector(done.global_position).is_equal(PLACE)
	assert_float(done.radius).is_equal(GameConfig.balance.footstep_radius_sprint)


func test_the_switches_sound_when_they_go_in_and_when_they_go_back() -> void:
	var sessions: Array[Node] = await _create_match(2, {TaskDraw.SWITCH: [PLACE, Vector3.ZERO]})
	# They are so short that they can end before somebody looks for them.
	get_tree().node_added.connect(_on_node_added)
	_press(sessions[1], _object(sessions[1], &"switch_0"))
	await _wait_for_the_host()
	assert_array(_heard).is_equal(
		[SOUNDS.find(SoundLibrary.SWITCH), SOUNDS.find(SoundLibrary.SWITCH)]
	)
	_heard.clear()
	_tasks(sessions[1]).notify_task_reset(TaskBoard.TWIN_SWITCHES)
	await get_tree().process_frame
	get_tree().node_added.disconnect(_on_node_added)
	# The two of that machine.
	assert_array(_heard).is_equal(
		[SOUNDS.find(SoundLibrary.SWITCH_RESET), SOUNDS.find(SoundLibrary.SWITCH_RESET)]
	)


func test_the_lever_and_its_hatch_sound_in_their_places() -> void:
	var lift: Vector3 = Vector3(10.0, 0.0, 0.0)
	var sessions: Array[Node] = await _create_match(
		2, {TaskDraw.LIFT_LEVER: [PLACE], TaskDraw.LIFT: [lift]}
	)
	assert_bool(_is_heard(sessions[0], SoundLibrary.LEVER)).is_false()
	assert_bool(_is_heard(sessions[0], SoundLibrary.HATCH)).is_false()
	get_tree().node_added.connect(_on_node_added)
	_press(sessions[1], _object(sessions[1], &"lift_lever"))
	assert_bool(await _until(func() -> bool: return _heard.size() == 4)).is_true()
	get_tree().node_added.disconnect(_on_node_added)
	for case: Array in [[SoundLibrary.LEVER, PLACE], [SoundLibrary.HATCH, lift]]:
		var id: StringName = case[0]
		var stream: AudioStream = SOUNDS.find(id)
		assert_int(_heard.count(stream)).is_equal(2)
		assert_vector(_places[_heard.find(stream)]).is_equal(case[1])


## It still has nothing to play.
func _on_node_added(node: Node) -> void:
	if node is PlacedSound:
		_note.call_deferred(node)


func _note(sound: PlacedSound) -> void:
	_heard.append(sound.current())
	_places.append(sound.global_position)


func _is_heard(session: Node, id: StringName) -> bool:
	return _find(session, id) != null


func _find(session: Node, id: StringName) -> PlacedSound:
	for node: Node in _levels[session].find_children("*", "Node3D", true, false):
		var sound: PlacedSound = node as PlacedSound
		if sound != null and sound.is_sounding() and sound.current() == SOUNDS.find(id):
			return sound
	return null
