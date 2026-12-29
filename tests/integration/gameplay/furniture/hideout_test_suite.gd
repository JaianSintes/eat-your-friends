class_name HideoutTestSuite
extends CaptureTestSuite
## Some furniture that opens, a chef, two ingredients and three machines.

const HIDEOUT: PackedScene = preload("res://gameplay/furniture/hideout.tscn")
const SIZE: Vector3 = Vector3(1.0, 0.7, 0.8)
## In front of the chef, that looks to -Z, with the ingredients in between.
const PLACE: Vector3 = Vector3(0.0, 0.1, -1.6)
const HIGH_PLACE: Vector3 = Vector3(0.6, 2.45, -1.6)
const CHEF_INDEX: int = 1

var _levels: Dictionary[Node, Node3D] = {}
## [is_open] of each time that a machine sees one move.
var _moves: Array[bool] = []
var _presses: int = 0


func before_test() -> void:
	super()
	_levels.clear()
	_moves.clear()
	EventBus.hideout_moved.connect(_note_move)


func after_test() -> void:
	EventBus.hideout_moved.disconnect(_note_move)
	super()


func _create_furniture(place: Vector3 = PLACE, size: Vector3 = SIZE, doors: int = 2) -> Array[Node]:
	var sessions: Array[Node] = await _create_match(CHEF_INDEX)
	for session: Node in sessions:
		var level: Node3D = auto_free(Node3D.new())
		add_child(level)
		_levels[session] = level
		var hideout: Hideout = HIDEOUT.instantiate()
		hideout.name = "Cupboard"
		hideout.size = size
		hideout.doors = doors
		hideout.position = place
		level.add_child(hideout)
		var find_player: Callable = func(id: int) -> PlayerBase: return _bodies.get(id)
		_services_of(session).interaction.begin(level, find_player)
		_hideouts(session).begin(level, find_player, _bodies.keys())
	await _wait_for_messages()
	return sessions


func _leave(sessions: Array[Node]) -> void:
	for session: Node in sessions:
		_services_of(session).finish()
		_levels[session].free()
		session.call("leave")
	for body: PlayerBase in _bodies.values():
		body.free()
	_bodies.clear()
	for post: StationPost in _posts:
		post.free()
	_posts.clear()


func _hide(sessions: Array[Node], index: int) -> void:
	await _use(sessions, index, true, 0)
	await _use(sessions, index, false, _id(sessions[index]))


## That player presses the key on it, and it ends like that in every machine.
func _use(sessions: Array[Node], index: int, is_open: bool, occupant: int) -> void:
	_press_on(sessions[index])
	assert_bool(await _until(_all_show.bind(sessions, is_open, occupant))).is_true()


func _press_on(session: Node) -> void:
	_presses += 1
	var object: Interactable = _hideout(session).interactable
	var middle: Vector3 = object.global_position + Vector3.UP * _hideout(session).size.y * 0.5
	_services_of(session).interaction.press(object, middle, _presses)


func _all_show(sessions: Array[Node], is_open: bool, occupant: int) -> bool:
	return sessions.all(
		func(session: Node) -> bool:
			var hideout: Hideout = _hideout(session)
			return hideout.is_open == is_open and hideout.occupant == occupant
	)


func _prompts(sessions: Array[Node]) -> Array[String]:
	var prompts: Array[String] = []
	for session: Node in sessions:
		prompts.append(_hideout(session).interactable.prompt.trim_prefix("INTERACT_HIDEOUT_"))
	return prompts


func _insides(sessions: Array[Node]) -> int:
	var count: int = 0
	for session: Node in sessions:
		count += _hideout(session).find_children("*", "HideoutInside", false, false).size()
	return count


func _hideout(session: Node) -> Hideout:
	return _levels[session].get_child(0) as Hideout


func _leaf(session: Node) -> HideoutLeaf:
	return _hideout(session).find_children("*", "HideoutLeaf", false, false)[0] as HideoutLeaf


func _hideouts(session: Node) -> HideoutLink:
	return _services_of(session).hideouts


func _services_of(session: Node) -> MatchServices:
	return session.get("services")


func _wait_for_messages() -> void:
	for _step: int in 6:
		await get_tree().process_frame
		await get_tree().physics_frame


func _note_move(is_open: bool, _place: Vector3) -> void:
	_moves.append(is_open)
