class_name LobbyLink
extends Node
## Carries what the players choose in the lobby. Each one asks the host, that decides and tells
## everybody all of it. Like MovementLink, it lives with the session.

signal changed

## The ones of everybody, to read them. To change them there are the functions below.
var current: LobbyChoices = LobbyChoices.new()

var _session: SessionLink


func start(session: SessionLink) -> void:
	_session = session
	_session.ended.connect(_reset.unbind(1))
	_session.player_joined.connect(_on_player_joined.unbind(1))
	_session.player_left.connect(_forget)


## With LobbyChoices.NOTHING, the local player lets go the one that it had.
func choose_ingredient(ingredient: StringName) -> void:
	request_ingredient.rpc_id(SessionLink.HOST_ID, ingredient)


func want_chef(value: bool) -> void:
	request_chef.rpc_id(SessionLink.HOST_ID, value)


func set_ready(value: bool) -> void:
	request_be_ready.rpc_id(SessionLink.HOST_ID, value)


## Whether there are enough players, all of them ready, and no match yet.
func can_start() -> bool:
	var player_ids: PackedInt32Array = _session.players()
	var allows_few: bool = GameConfig.allows_small_matches()
	var is_possible: bool = JoinRules.can_start(
		player_ids.size(), current.are_ready(player_ids), allows_few
	)
	return is_possible and not _session.is_locked


## Only the host.
func expel(player_id: int) -> void:
	_session.expel(player_id)


## In every machine: the match is over.
func return_to_lobby() -> void:
	current.clear_ready()
	changed.emit()


@rpc("any_peer", "call_local", "reliable")
func request_ingredient(ingredient: StringName) -> void:
	var player_id: int = _find_who_asks()
	if player_id != 0:
		if current.choose(player_id, ingredient):
			_announce(_session.players())
		else:
			print("[lobby] %d cannot have '%s'" % [player_id, ingredient])
			# So that its screen shows again what there is.
			_announce([player_id])


@rpc("any_peer", "call_local", "reliable")
func request_chef(value: bool) -> void:
	var player_id: int = _find_who_asks()
	if player_id != 0:
		current.want_chef(player_id, value)
		_announce(_session.players())


@rpc("any_peer", "call_local", "reliable")
func request_be_ready(value: bool) -> void:
	var player_id: int = _find_who_asks()
	if player_id != 0:
		current.set_ready(player_id, value)
		_announce(_session.players())


@rpc("authority", "call_local", "reliable")
func notify_choices(
	player_ids: PackedInt32Array,
	ingredients: Array[StringName],
	wants_chef: Array[bool],
	is_ready: Array[bool]
) -> void:
	var count: int = player_ids.size()
	if [ingredients.size(), wants_chef.size(), is_ready.size()] != [count, count, count]:
		print("[lobby] ignored what the others choose: it is not valid")
		return
	current = LobbyChoices.new()
	for index: int in count:
		var player_id: int = player_ids[index]
		if ingredients[index] != LobbyChoices.NOTHING:
			current.choose(player_id, ingredients[index])
		current.want_chef(player_id, wants_chef[index])
		current.set_ready(player_id, is_ready[index])
	changed.emit()


## Only on the host: all of it, to those players.
func _announce(receivers: PackedInt32Array) -> void:
	var player_ids: PackedInt32Array = _session.players()
	var ingredients: Array[StringName] = []
	var wants_chef: Array[bool] = []
	var is_ready: Array[bool] = []
	for player_id: int in player_ids:
		ingredients.append(current.ingredient_of(player_id))
		wants_chef.append(current.wants_chef(player_id))
		is_ready.append(current.is_ready(player_id))
	for player_id: int in receivers:
		notify_choices.rpc_id(player_id, player_ids, ingredients, wants_chef, is_ready)


## The player that sends this request, or 0 if it does not count now.
func _find_who_asks() -> int:
	if not multiplayer.is_server():
		return 0
	var player_id: int = multiplayer.get_remote_sender_id()
	# Who is connected but not accepted chooses nothing, and in a match nothing changes.
	if _session.players().has(player_id) and not _session.is_locked:
		return player_id
	print("[lobby] ignored what %d chooses" % player_id)
	return 0


## Whoever joins does not know what the others have.
func _on_player_joined() -> void:
	if multiplayer.is_server():
		_announce(_session.players())


func _forget(player_id: int) -> void:
	current.forget(player_id)
	changed.emit()


func _reset() -> void:
	current = LobbyChoices.new()
	changed.emit()
