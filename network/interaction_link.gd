class_name InteractionLink
extends Node
## Service that lets the players use the objects of the level (TECH_SPEC §5.5). A client asks,
## and the host decides and tells everybody.

const NOBODY: PackedInt32Array = []

## Gives the players of the session: who is connected but not accepted hears nothing.
var get_players: Callable = func() -> PackedInt32Array: return NOBODY

var _level: Node
## Gives the PlayerBase of a player, or null.
var _find_player: Callable
## Only on the host.
var _holds: HoldTable = HoldTable.new()
var _points: Dictionary[int, Vector3] = {}


func _ready() -> void:
	set_physics_process(false)


## Only while somebody holds the key. Who goes away stops using the object.
func _physics_process(delta: float) -> void:
	for player_id: int in _holds.players():
		var object: Interactable = _find_object(_holds.object_of(player_id))
		var player: PlayerBase = _find_player.call(player_id)
		if object == null or player == null:
			forget(player_id)
		elif not object.is_available_to(player_id):
			forget(player_id)
		elif InteractionRules.find_reach_problem(player, object, _points[player_id]) != &"":
			forget(player_id)
	for player_id: int in _holds.advance(delta):
		var object_id: StringName = _holds.object_of(player_id)
		forget(player_id)
		_tell_used(object_id, player_id)


## The match is ready. Objects out of `level` do not exist.
func begin(level: Node, find_player: Callable) -> void:
	finish()
	_level = level
	_find_player = find_player
	for object: Interactable in InteractionRules.find_wrong_ids(level):
		push_error("[net] the id '%s' of %s is empty or repeated" % [object.id, object.name])


## In every machine, because the host will not say any more who lets go.
func finish() -> void:
	for object: Interactable in _find_objects():
		_show_using(object.users, false)
		object.let_everybody_go()
	_level = null
	_holds = HoldTable.new()
	_points.clear()
	set_physics_process(false)


## The local player presses the key on an object.
func press(object: Interactable, point: Vector3, number: int) -> void:
	request_interact.rpc_id(SessionLink.HOST_ID, object.id, point, number)


func release() -> void:
	request_release.rpc_id(SessionLink.HOST_ID)


## Only the host: that player stops holding, or has left.
func forget(player_id: int) -> void:
	var object_id: StringName = _holds.object_of(player_id)
	if object_id.is_empty():
		return
	var object: Interactable = _find_object(object_id)
	if object != null and object.keeps_progress:
		object.done = minf(object.done + _holds.elapsed_of(player_id), object.hold_time)
	_holds.stop(player_id)
	_points.erase(player_id)
	set_physics_process(not _holds.players().is_empty())
	_tell_users(object_id)


@rpc("any_peer", "call_local", "reliable")
func request_interact(object_id: StringName, point: Vector3, press_number: int) -> void:
	if not multiplayer.is_server():
		return
	var player_id: int = multiplayer.get_remote_sender_id()
	var player: PlayerBase = _find_player.call(player_id) if _level != null else null
	forget(player_id)
	var object: Interactable = _find_object(object_id)
	var rejection: StringName = InteractionRules.find_rejection(player, object, point)
	if not rejection.is_empty():
		# The name comes from the client: only the ones of the level go to the log.
		var object_name: StringName = object.id if object != null else &"an object"
		print("[net] %d cannot use %s: %s" % [player_id, object_name, rejection])
		return
	if object.hold_time <= 0.0:
		_tell_used(object_id, player_id)
		return
	_holds.start(player_id, object_id, press_number, object.hold_time - object.done)
	_points[player_id] = point
	set_physics_process(true)
	_tell_users(object_id)


@rpc("any_peer", "call_local", "reliable")
func request_release() -> void:
	if multiplayer.is_server():
		forget(multiplayer.get_remote_sender_id())


@rpc("authority", "call_local", "reliable")
func notify_users(
	object_id: StringName, users: PackedInt32Array, presses: PackedInt32Array, done: float
) -> void:
	var object: Interactable = _find_object(object_id)
	if object != null:
		_show_using(object.users, false)
		_show_using(users, true)
		object.set_users(users, presses, done)


@rpc("authority", "call_local", "reliable")
func notify_used(object_id: StringName, player_id: int) -> void:
	var object: Interactable = _find_object(object_id)
	if object != null:
		var player: PlayerBase = _find_player.call(player_id)
		if player != null:
			player.visual.do_once(LookMoves.USE)
		object.announce_use(player_id)


## For the others to see who works.
func _show_using(player_ids: PackedInt32Array, is_using: bool) -> void:
	for player_id: int in player_ids:
		var player: PlayerBase = _find_player.call(player_id)
		if player != null:
			player.interactor.is_using = is_using


func _tell_users(object_id: StringName) -> void:
	var users: PackedInt32Array = _holds.users_of(object_id)
	var presses: PackedInt32Array = []
	for user_id: int in users:
		presses.append(_holds.press_of(user_id))
	var object: Interactable = _find_object(object_id)
	var done: float = object.done if object != null else 0.0
	var players: PackedInt32Array = get_players.call()
	for player_id: int in players:
		notify_users.rpc_id(player_id, object_id, users, presses, done)


## The host is the last one: what it does with the use can send more messages, and the others
## have to hear of the use before.
func _tell_used(object_id: StringName, user_id: int) -> void:
	var players: PackedInt32Array = get_players.call()
	for player_id: int in players:
		if player_id != SessionLink.HOST_ID:
			notify_used.rpc_id(player_id, object_id, user_id)
	notify_used(object_id, user_id)


func _find_object(object_id: StringName) -> Interactable:
	for object: Interactable in _find_objects():
		if object.id == object_id:
			return object
	return null


## The ones of the level.
func _find_objects() -> Array[Interactable]:
	var found: Array[Interactable] = []
	if is_instance_valid(_level) and _level.is_inside_tree():
		for node: Node in get_tree().get_nodes_in_group(Interactable.GROUP):
			if _level.is_ancestor_of(node):
				found.append(node as Interactable)
	return found
