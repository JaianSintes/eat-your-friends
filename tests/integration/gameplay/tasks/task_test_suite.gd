class_name TaskTestSuite
extends SessionTestSuite
## A match with tasks between a host and its clients. Each machine has its own level, one on top
## of the other: only the bodies of the host are checked.

const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")
const CHEF_SCENE: PackedScene = preload("res://entities/chef/chef.tscn")
const NOBODY: int = -1

## Tasks completed, as [task, players], and progress, as [task, progress], in all the machines.
var _completed: Array[Array] = []
var _progress: Array[Array] = []
var _bodies: Dictionary[int, PlayerBase] = {}
var _levels: Dictionary[Node, Node3D] = {}
var _presses: int = 0
## Who is each one. Who is not here is an ingredient.
var _cast: Dictionary[int, StringName] = {}
## Which of the sessions is the chef, or NOBODY.
var _chef_index: int = NOBODY
## The objects of the match, besides the ones of the tasks.
var _spots: Array[ItemSpot] = []


func before_test() -> void:
	super()
	_completed.clear()
	_progress.clear()
	_bodies.clear()
	_levels.clear()
	_cast.clear()
	_chef_index = NOBODY
	_spots.clear()
	EventBus.task_completed.connect(_note_completed)
	EventBus.task_progressed.connect(_note_progress)


func after_test() -> void:
	EventBus.task_completed.disconnect(_note_completed)
	EventBus.task_progressed.disconnect(_note_progress)
	super()


## `places` are the markers of the level: group and positions. They are not packed arrays: in
## 4.7.2, a constant dictionary keeps them as an Array inside, and reading them can crash.
func _create_match(count: int, places: Dictionary[StringName, Array]) -> Array[Node]:
	var sessions: Array[Node] = await _create_sessions(count)
	if _chef_index != NOBODY:
		_cast[_id(sessions[_chef_index])] = GameConfig.CHEF
	for session: Node in sessions:
		var is_the_chef: bool = _cast.get(_id(session)) == GameConfig.CHEF
		var body: PlayerBase = (CHEF_SCENE if is_the_chef else PLAYER).instantiate()
		sessions[0].add_child(body)
		body.set_physics_process(false)
		body.sync.set("_body", body)
		body.player_id = _id(session)
		_bodies[body.player_id] = body
		var level: Node3D = auto_free(Node3D.new())
		add_child(level)
		for group: StringName in places:
			for place: Vector3 in places[group]:
				var marker: Marker3D = Marker3D.new()
				marker.add_to_group(group)
				marker.position = place
				level.add_child(marker)
		_levels[session] = level
		_tasks(session).prepare(1)
		var find_player: Callable = func(id: int) -> PlayerBase: return _bodies.get(id)
		_tasks(session).begin(level, find_player)
		for other: Node in sessions:
			_cast.get_or_add(_id(other), GameConfig.INGREDIENT)
		_items(session).begin(level, find_player, _cast, _tasks(session).spots + _spots)
		_interaction(session).begin(level, find_player)
	for _step: int in 3:
		await get_tree().physics_frame
	return sessions


## That player holds the object, pointing at its middle.
func _press(session: Node, object: Interactable) -> void:
	_presses += 1
	_interaction(session).press(object, object.global_position, _presses)


func _release(session: Node) -> void:
	_interaction(session).release()


func _object(session: Node, id: StringName) -> Interactable:
	for node: Node in get_tree().get_nodes_in_group(Interactable.GROUP):
		var object: Interactable = node
		if object.id == id and _levels[session].is_ancestor_of(object):
			return object
	return null


func _tasks(session: Node) -> TaskLink:
	return session.get("tasks")


func _services(session: Node) -> MatchServices:
	return session.get("services")


func _items(session: Node) -> ItemLink:
	return _services(session).items


## The first one of that kind.
func _item(session: Node, id: StringName = TaskBoard.FUSE) -> Item:
	for item: Item in _items(session).board.items():
		if item.id == id:
			return item
	return null


## Who has it in one of its slots, or 0.
func _carrier_of(session: Node, id: StringName = TaskBoard.FUSE) -> int:
	for player_id: int in _cast:
		if _items(session).board.find_carried(player_id, id) != Pockets.NOTHING:
			return player_id
	return 0


## That player takes it, and everybody knows.
func _take(sessions: Array[Node], index: int, id: StringName = TaskBoard.FUSE) -> void:
	_press(sessions[index], _item(sessions[index], id).interactable)
	var is_known: Callable = func() -> bool:
		return sessions.all(
			func(session: Node) -> bool: return _carrier_of(session, id) == _id(sessions[index])
		)
	assert_bool(await _until(is_known)).is_true()
	_release(sessions[index])


func _interaction(session: Node) -> InteractionLink:
	return session.get("interaction")


func _id(session: Node) -> int:
	return session.multiplayer.get_unique_id()


## What the host says of each message of who walks between two places, with those metres
## between two of them. The body goes some messages behind.
func _walk(player_id: int, from: Vector3, to: Vector3, step: float) -> Array[StringName]:
	const BEHIND: int = 4
	var body: PlayerBase = _bodies[player_id]
	var now: Array[float] = [0.0]
	var places: Array[Vector3] = []
	var problems: Array[StringName] = []
	body.sync.clock = func() -> float: return now[0]
	body.sync.buffer.clear()
	body.teleport(from)
	body.sync.start_checking(body.global_position)
	await _wait_for_the_host()
	var way: Vector3 = from
	while not way.is_equal_approx(to):
		way = way.move_toward(to, step)
		now[0] += 1.0 / MovementSync.SENDS_PER_SECOND
		places.append(way)
		var state: MovementState = MovementState.create(now[0], places[-1], Vector2.ZERO, false)
		var problem: StringName = body.sync.find_problem(state)
		if not problem.is_empty():
			problems.append(problem)
			break
		body.sync.buffer.add(state, now[0])
		body.global_position = places[maxi(places.size() - BEHIND, 0)]
		await get_tree().physics_frame
		await get_tree().physics_frame
	return problems


## The margin after closing passes, without waiting for it.
func _let_the_gates_forget(sessions: Array[Node]) -> void:
	for session: Node in sessions:
		for gate: Gate in _levels[session].find_children("*", "Gate", true, false):
			# In the game it passes by itself.
			assert_bool(gate.is_physics_processing()).is_true()
			gate._physics_process(Gate.LATE)


## The messages arrive with the drawn frames, and the level sees them in its next physics step:
## when a test starts, several of those steps can pass in only one frame.
func _wait_for_the_host() -> void:
	for _step: int in 6:
		await get_tree().process_frame
		await get_tree().physics_frame


func _note_completed(task: StringName, player_ids: PackedInt32Array) -> void:
	_completed.append([task, Array(player_ids)])


func _note_progress(task: StringName, progress: float) -> void:
	_progress.append([task, progress])
