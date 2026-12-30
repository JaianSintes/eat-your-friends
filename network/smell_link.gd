class_name SmellLink
extends Node
## Service of the smell of the chef (GDD §5.3): the chef asks to smell, and the host decides when
## it starts, whether it moves too soon, and what trails there are around it. Everybody knows that
## it smells, and only the chef gets the trails.
##
## It lives with the session, like the other links: a message that arrives out of the match is
## ignored without errors.

## Only in the machine of the chef: there is a fire, and it smells nothing else.
signal smelt_burning

const NOT_THE_CHEF: StringName = &"not_the_chef"
const NOT_PLAYING: StringName = &"not_playing"
const CARRYING: StringName = &"carrying"
const IN_USE: StringName = &"in_use"
const WAITING: StringName = &"waiting"
const IN_THE_AIR: StringName = &"in_the_air"

## Gives the players of the session.
var get_players: Callable = func() -> PackedInt32Array: return PackedInt32Array()
var capture: CaptureLink
var fire: FireLink
## Seconds until the chef can smell again. The one of the host decides; the one of the chef is
## only shown.
var cooldown_left: float = 0.0

## Null out of a match, and in the matches without a chef.
var _smell: Smell
var _find_player: Callable = func(_player_id: int) -> PlayerBase: return null
var _ingredients: Array[int] = []
## Only on the host: seconds until it finds somebody.
var _left: float = 0.0
## Only on the host: where each ingredient has been, with its own clock.
var _trails: Dictionary[int, ScentTrail] = {}
var _now: float = 0.0


func _ready() -> void:
	set_physics_process(false)
	# Every machine hears it. With somebody in its arms it does not smell.
	EventBus.ingredient_grabbed.connect(_on_grabbed.unbind(2))


func _physics_process(delta: float) -> void:
	cooldown_left = maxf(cooldown_left - delta, 0.0)
	if not multiplayer.is_server():
		return
	_record(delta)
	if _smell.is_active:
		_advance(delta)


## The players are in the level, and the captures know it.
func begin(find_player: Callable, characters: Dictionary[int, StringName]) -> void:
	finish()
	for player_id: int in characters:
		if characters[player_id] != GameConfig.CHEF:
			_ingredients.append(player_id)
			continue
		var body: PlayerBase = find_player.call(player_id)
		if body is Chef:
			var chef: Chef = body
			_smell = Smell.new()
			_smell.name = "Smell"
			_smell.body = chef
			_smell.link = self
			chef.add_child(_smell)
			chef.smell = _smell
	_find_player = find_player
	set_physics_process(_smell != null)


func finish() -> void:
	if is_instance_valid(_smell) and _smell.is_active:
		_smell.finish()
	_smell = null
	_ingredients.clear()
	_trails.clear()
	cooldown_left = 0.0
	set_physics_process(false)


## The match does not go on without the chef.
func forget(player_id: int) -> void:
	_ingredients.erase(player_id)
	_trails.erase(player_id)
	if _smell != null and _smell.body.player_id == player_id:
		finish()


func is_smelling() -> bool:
	return _smell != null and _smell.is_active


## The chef of this machine presses the key.
func press() -> void:
	request_smell.rpc_id(SessionLink.HOST_ID)


## The chef of this machine has moved before the end.
func stop() -> void:
	request_smell_end.rpc_id(SessionLink.HOST_ID)


@rpc("any_peer", "call_local", "reliable")
func request_smell() -> void:
	if not multiplayer.is_server():
		return
	var player_id: int = multiplayer.get_remote_sender_id()
	var rejection: StringName = _find_rejection(player_id)
	if not rejection.is_empty():
		print("[smell] ignored the one of %d: %s" % [player_id, rejection])
		return
	print("[smell] the chef smells")
	_left = GameConfig.balance.smell_channel_time
	var players: PackedInt32Array = get_players.call()
	for id: int in players:
		notify_smell_started.rpc_id(id)


@rpc("any_peer", "call_local", "reliable")
func request_smell_end() -> void:
	if not multiplayer.is_server() or not is_smelling():
		return
	if multiplayer.get_remote_sender_id() == _smell.body.player_id:
		_cancel()


@rpc("authority", "call_local", "reliable")
func notify_smell_started() -> void:
	if _smell == null:
		return
	_smell.start()
	EventBus.smell_started.emit()


## It has finished, or it has been cancelled.
@rpc("authority", "call_local", "reliable")
func notify_smell_ended() -> void:
	if is_smelling():
		_smell.finish()


## Only for the chef, and only when it finishes: also if there is nobody. `places` has the trails
## one after another, and `lengths` how many places each one has.
@rpc("authority", "call_local", "reliable")
func notify_smell_revealed(
	player_ids: PackedInt32Array, lengths: PackedInt32Array, places: PackedVector3Array
) -> void:
	if _smell == null:
		return
	var is_possible: bool = (
		player_ids.size() <= _ingredients.size() and player_ids.size() == lengths.size()
	)
	if not is_possible or not ScentTrail.are_whole(lengths, places):
		print("[smell] ignored the trails: they are not valid")
		return
	cooldown_left = _cooldown()
	var trails: Array[PackedVector3Array] = []
	var start: int = 0
	for length: int in lengths:
		trails.append(places.slice(start, start + length))
		start += length
	_smell.body.scents.show_trails(trails, GameConfig.balance.smell_reveal_duration)
	EventBus.smell_revealed.emit(player_ids)


## Only for the chef, with its dish: where they are now.
@rpc("authority", "call_local", "reliable")
func notify_smell_places(places: PackedVector3Array) -> void:
	if _smell == null or places.size() > _ingredients.size():
		return
	if Array(places).all(func(place: Vector3) -> bool: return place.is_finite()):
		_smell.body.silhouettes.show_at(places, GameConfig.balance.keen_nose_duration)


## Only for the chef. It costs nothing.
@rpc("authority", "call_local", "reliable")
func notify_smell_burning() -> void:
	if _smell != null:
		smelt_burning.emit()


## Why that player cannot smell now, or empty.
func _find_rejection(player_id: int) -> StringName:
	# Nobody plays until everybody has loaded.
	if capture.rules == null or _smell == null or not _smell.body.can_move:
		return NOT_PLAYING
	if player_id != _smell.body.player_id:
		return NOT_THE_CHEF
	if capture.rules.carried() != CaptureLink.NOBODY:
		return CARRYING
	if _smell.is_active or _smell.body.is_busy() or _smell.body.is_masked():
		return IN_USE
	return WAITING if cooldown_left > 0.0 else _find_floor_problem()


func _find_floor_problem() -> StringName:
	var chef: Chef = _smell.body
	return &"" if chef.probe.is_held_at(chef.sync.latest_place()) else IN_THE_AIR


## Only on the host.
func _record(delta: float) -> void:
	_now += delta
	for player_id: int in _ingredients:
		var player: PlayerBase = _find_player.call(player_id)
		if player != null:
			var trail: ScentTrail = _trails.get_or_add(player_id, ScentTrail.new())
			trail.add(player.global_position, _now)


## Only on the host.
func _advance(delta: float) -> void:
	if _smell.has_moved(delta):
		_cancel()
		return
	_left -= delta
	if _left > 0.0:
		return
	if fire.is_alarm_on():
		print("[smell] the chef smells the fire")
		notify_smell_burning.rpc_id(_smell.body.player_id)
	else:
		_reveal()
	_tell_ended()


## It costs nothing.
func _cancel() -> void:
	print("[smell] the chef has moved")
	_tell_ended()


func _reveal() -> void:
	var chef: Chef = _smell.body
	var nose: Vector3 = chef.head().global_position
	var found: PackedInt32Array = []
	var lengths: PackedInt32Array = []
	var places: PackedVector3Array = []
	var world: World3D = chef.get_world_3d()
	var reaches: Callable = func(place: Vector3) -> bool:
		return SmellReach.reaches(world, nose, place, chef.hunger_phase)
	# What they do since they hear it is not in the trail: it does not say where they are.
	var until: float = _now - GameConfig.balance.smell_channel_time
	for player_id: int in _ingredients:
		if not _trails.has(player_id) or not capture.rules.is_in_play(player_id):
			continue
		var side: float = randf_range(0.0, TAU)
		var trail: PackedVector3Array = _trails[player_id].blurred(_now, until, side, reaches)
		# Whoever left it can be far away by now.
		if not trail.is_empty():
			found.append(player_id)
			lengths.append(trail.size())
			places.append_array(trail)
	print("[smell] the chef finds %d" % found.size())
	cooldown_left = _cooldown()
	notify_smell_revealed.rpc_id(chef.player_id, found, lengths, places)
	if chef.perks.has(ChefPerks.KEEN_NOSE):
		notify_smell_places.rpc_id(chef.player_id, _find_near(chef.global_position))


## Behind the walls too.
func _find_near(from: Vector3) -> PackedVector3Array:
	var places: PackedVector3Array = []
	for player_id: int in _ingredients:
		var body: PlayerBase = _find_player.call(player_id)
		if body == null or not capture.rules.is_free(player_id):
			continue
		if body.global_position.distance_to(from) <= GameConfig.balance.keen_nose_range:
			places.append(body.global_position)
	return places


func _tell_ended() -> void:
	var players: PackedInt32Array = get_players.call()
	for id: int in players:
		notify_smell_ended.rpc_id(id)


func _cooldown() -> float:
	return GameConfig.balance.smell_cooldown_by_phase[_smell.body.hunger_phase]


func _on_grabbed() -> void:
	if is_smelling():
		_smell.finish()
