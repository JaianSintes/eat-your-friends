class_name MatchLink
extends Node
## Tells everybody that the match starts, and that they can move once all have loaded it.
## Only the host decides it.

## With the character of each player: they are known while the match loads. The number draws the
## places of the tasks, the same ones in every machine.
signal started(characters: Dictionary[int, StringName], random_seed: int)
signal everybody_loaded
## Only on the host: that player has used up the time to load.
signal took_too_long(player_id: int)

## Development: always that number for the places of the tasks. 0 draws a new one each time.
var fixed_seed: int = 0

## Only while somebody is loading.
var _gate: LoadGate


func _ready() -> void:
	set_process(false)


## After the link of the session: who leaves in this frame is no longer waited for.
func _process(delta: float) -> void:
	for player_id: int in _gate.advance(delta):
		print("[net] %d took too long to load" % player_id)
		took_too_long.emit(player_id)
	if _gate.is_open():
		var player_ids: PackedInt32Array = _gate.loaded()
		reset()
		for player_id: int in player_ids:
			notify_everybody_loaded.rpc_id(player_id)


## Of the command line, only in debug builds.
func use_options(options: LocalLaunch) -> void:
	fixed_seed = options.task_seed if OS.is_debug_build() else 0
	if options.ingredient_size != 0:
		GameConfig.debug_ingredient_size = options.ingredient_size


## Only for the players accepted in the session: who is still connecting does not enter.
func start(characters: Dictionary[int, StringName], load_timeout: float) -> void:
	var player_ids: PackedInt32Array = PackedInt32Array(characters.keys())
	_gate = LoadGate.new(player_ids, SessionLink.HOST_ID, load_timeout)
	set_process(true)
	var random_seed: int = fixed_seed if fixed_seed != 0 else randi()
	var size: int = GameConfig.wanted_ingredient_size()
	for player_id: int in player_ids:
		notify_match_started.rpc_id(player_id, player_ids, characters.values(), random_seed, size)


func reset() -> void:
	_gate = null
	set_process(false)


func forget(player_id: int) -> void:
	if _gate != null:
		_gate.forget(player_id)


## The host also asks: its request follows the same way as the others.
@rpc("any_peer", "call_local", "reliable")
func request_loaded() -> void:
	if not multiplayer.is_server():
		return
	var player_id: int = multiplayer.get_remote_sender_id()
	if _gate == null or not _gate.mark_loaded(player_id):
		print("[net] ignored that %d has loaded: nobody was waiting" % player_id)


## With the size of the ingredients too: every machine has to use the one of the host.
@rpc("authority", "call_local", "reliable")
func notify_match_started(
	player_ids: PackedInt32Array, characters: Array[StringName], random_seed: int, size: int
) -> void:
	var is_known: Callable = func(id: StringName) -> bool: return GameConfig.CHARACTERS.has(id)
	if player_ids.size() != characters.size() or not characters.all(is_known):
		print("[net] ignored the start of the match: its characters are not valid")
		return
	if not GameConfig.use_ingredient_size(size):
		print("[net] ignored the start of the match: there is no size %d" % size)
		return
	var drawn: Dictionary[int, StringName] = {}
	for index: int in player_ids.size():
		drawn[player_ids[index]] = characters[index]
	started.emit(drawn, random_seed)
	for player_id: int in drawn:
		var is_chef: bool = drawn[player_id] == GameConfig.CHEF
		var ingredient: StringName = &"" if is_chef else drawn[player_id]
		EventBus.role_assigned.emit(player_id, &"chef" if is_chef else &"ingredient", ingredient)


@rpc("authority", "call_local", "reliable")
func notify_everybody_loaded() -> void:
	everybody_loaded.emit()
