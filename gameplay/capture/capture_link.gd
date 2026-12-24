class_name CaptureLink
extends Node
## Service of the captures (GDD §5.2 and §6): the chef catches the ingredients and places them,
## they marinate, and the others rescue them. A player asks, and the host decides and tells
## everybody.
##
## It lives with the session, like the other links: a message that arrives out of the match is
## ignored without errors.

const NOBODY: int = 0
const NOT_PLAYING: StringName = &"not_playing"
const NOT_THE_CHEF: StringName = &"not_the_chef"
const CARRYING: StringName = &"carrying"
const WAITING: StringName = &"waiting"
const NOBODY_THERE: StringName = &"nobody_there"
const NOT_CARRYING: StringName = &"not_carrying"
const NO_POST: StringName = &"no_post"

## Gives the players of the session: who is connected but not accepted hears nothing.
var get_players: Callable = func() -> PackedInt32Array: return PackedInt32Array()
## Seconds. The tests give their own, so that they do not wait.
var clock: Callable = func() -> float: return Time.get_ticks_usec() / 1_000_000.0
## Only on the host, and only during a match.
var rules: CaptureRules

## Gives the PlayerBase of a player, or null.
var _find_player: Callable = func(_player_id: int) -> PlayerBase: return null
## Character of each player.
var _characters: Dictionary[int, StringName] = {}
## Status of each ingredient, as this machine knows it. Empty out of a match.
var _statuses: Dictionary[int, CaptureRules.Status] = {}
## Only on the host: until then, the chef recovers from a miss.
var _waits_until: float = 0.0


func _ready() -> void:
	set_physics_process(false)


## Only on the host: the time of who marinates passes.
func _physics_process(delta: float) -> void:
	rules.advance(delta)


## The match is ready, with the character of each player.
func begin(find_player: Callable, characters: Dictionary[int, StringName]) -> void:
	finish()
	_find_player = find_player
	_characters = characters.duplicate()
	var limits: Dictionary[int, int] = {}
	for player_id: int in characters:
		if characters[player_id] != GameConfig.CHEF:
			_statuses[player_id] = CaptureRules.Status.FREE
			limits[player_id] = GameConfig.characters[characters[player_id]].captures_to_eliminate
	if multiplayer.is_server():
		rules = CaptureRules.new(GameConfig.balance.marinate_duration, limits)
		rules.grabbed.connect(_tell_grabbed)
		rules.eliminated.connect(_tell_eliminated)
		set_physics_process(true)
	for post: StationPost in StationPost.find_all(get_tree()):
		post.rescue.can_use = _can_rescue.bind(post.ingredient)
		post.rescue.used.connect(_on_rescue_held.bind(post.ingredient))


func finish() -> void:
	_characters.clear()
	_statuses.clear()
	rules = null
	set_physics_process(false)
	_waits_until = 0.0


## That player has left the session.
func forget(player_id: int) -> void:
	_statuses.erase(player_id)
	if rules != null:
		rules.forget(player_id)


## The local chef presses the key: to place who it carries, or to grab somebody. It chooses with
## what it sees, and the host checks it.
func press(chef: Chef) -> void:
	var carried: Array[int] = _players_in(CaptureRules.Status.CARRIED)
	if not carried.is_empty():
		var post: StationPost = StationPost.find_in_front_of(chef)
		if post != null and post.ingredient == _characters[carried[0]]:
			request_place.rpc_id(SessionLink.HOST_ID, chef.input.yaw)
		return
	var candidates: Array[PlayerBase] = []
	for player_id: int in _players_in(CaptureRules.Status.FREE):
		var player: PlayerBase = _find_player.call(player_id)
		if player != null:
			candidates.append(player)
	var yaw: float = chef.input.yaw
	var target: PlayerBase = GrabRules.find_target(chef.global_position, yaw, candidates)
	request_grab.rpc_id(SessionLink.HOST_ID, NOBODY if target == null else target.player_id, yaw)


## `target_id` is NOBODY if the chef reaches nobody: that is a miss too.
@rpc("any_peer", "call_local", "reliable")
func request_grab(target_id: int, yaw: float) -> void:
	if not multiplayer.is_server():
		return
	var player_id: int = multiplayer.get_remote_sender_id()
	var chef: PlayerBase = _find_player.call(player_id) if rules != null else null
	var rejection: StringName = _find_rejection(chef)
	if not rejection.is_empty():
		print("[capture] ignored the grab of %d: %s" % [player_id, rejection])
		return
	var problem: StringName = _find_miss(chef, target_id, yaw)
	if problem.is_empty():
		rules.grab(target_id)
		return
	_waits_until = clock.call() + GameConfig.balance.grab_miss_cooldown
	print("[capture] %d misses: %s" % [player_id, problem])


## The chef leaves the one that it carries in its post.
@rpc("any_peer", "call_local", "reliable")
func request_place(yaw: float) -> void:
	if not multiplayer.is_server():
		return
	var player_id: int = multiplayer.get_remote_sender_id()
	var chef: PlayerBase = _find_player.call(player_id) if rules != null else null
	var rejection: StringName = _find_place_problem(chef, yaw)
	if not rejection.is_empty():
		print("[capture] %d cannot place anybody: %s" % [player_id, rejection])
		return
	var ingredient_id: int = rules.carried()
	rules.place()
	_tell_placed(ingredient_id, _post_of(ingredient_id))


@rpc("authority", "call_local", "reliable")
func notify_ingredient_grabbed(player_id: int, captures: int) -> void:
	if not _set_status(player_id, CaptureRules.Status.CARRIED):
		return
	var ingredient: PlayerBase = _find_player.call(player_id)
	if ingredient != null:
		var chef: PlayerBase = _find_player.call(_characters.find_key(GameConfig.CHEF))
		ingredient.captivity.be_carried(chef)
	EventBus.ingredient_grabbed.emit(player_id, captures)


## `post_index` is the place of its post in the order of the level.
@rpc("authority", "call_local", "reliable")
func notify_ingredient_placed(player_id: int, post_index: int, duration: float) -> void:
	var posts: Array[StationPost] = StationPost.find_all(get_tree())
	if post_index < 0 or post_index >= posts.size():
		print("[capture] ignored the post %d: there is none" % post_index)
		return
	if not _set_status(player_id, CaptureRules.Status.MARINATING):
		return
	var ingredient: PlayerBase = _find_player.call(player_id)
	if ingredient != null:
		ingredient.captivity.be_placed(posts[post_index].seat_place())
	EventBus.marinating_started.emit(player_id, post_index, duration)


## It appears in front of its post.
@rpc("authority", "call_local", "reliable")
func notify_ingredient_rescued(player_id: int, rescuer_id: int) -> void:
	if not _set_status(player_id, CaptureRules.Status.FREE):
		return
	var ingredient: PlayerBase = _find_player.call(player_id)
	var post_index: int = _post_of(player_id)
	if ingredient != null and post_index >= 0:
		var post: StationPost = StationPost.find_all(get_tree())[post_index]
		ingredient.captivity.be_released(post.global_position)
	EventBus.ingredient_rescued.emit(player_id, rescuer_id)


@rpc("authority", "call_local", "reliable")
func notify_ingredient_eliminated(player_id: int, reason: StringName) -> void:
	if not _set_status(player_id, CaptureRules.Status.ELIMINATED):
		return
	var ingredient: PlayerBase = _find_player.call(player_id)
	if ingredient != null:
		ingredient.captivity.be_out(Captivity.ELIMINATED)
	EventBus.ingredient_eliminated.emit(player_id, reason)


## ExitLink says it. False out of a match.
func mark_escaped(player_id: int) -> bool:
	return _set_status(player_id, CaptureRules.Status.ESCAPED)


## False if it is not an ingredient. Out of a match nobody is: it can arrive before or after it.
func _set_status(player_id: int, status: CaptureRules.Status) -> bool:
	var is_ingredient: bool = _characters.get(player_id, GameConfig.CHEF) != GameConfig.CHEF
	if is_ingredient:
		_statuses[player_id] = status
	elif not _characters.is_empty():
		print("[capture] ignored the state of %d: it is not an ingredient" % player_id)
	return is_ingredient


func _players_in(status: CaptureRules.Status) -> Array[int]:
	return _statuses.keys().filter(func(id: int) -> bool: return _statuses[id] == status)


## Only a free ingredient, and only while somebody marinates in that post.
func _can_rescue(player_id: int, ingredient: StringName) -> bool:
	return (
		_statuses.get(player_id) == CaptureRules.Status.FREE
		and _find_marinating(ingredient) != NOBODY
	)


func _find_marinating(ingredient: StringName) -> int:
	for player_id: int in _players_in(CaptureRules.Status.MARINATING):
		if _characters[player_id] == ingredient:
			return player_id
	return NOBODY


## Every machine hears it, but only the host has the rules.
func _on_rescue_held(rescuer_id: int, ingredient: StringName) -> void:
	var player_id: int = _find_marinating(ingredient)
	if rules != null and rules.rescue(player_id, rescuer_id):
		_tell_rescued(player_id, rescuer_id)


func _find_place_problem(player: PlayerBase, yaw: float) -> StringName:
	if player == null:
		return NOT_PLAYING
	if not player is Chef:
		return NOT_THE_CHEF
	if rules.carried() == NOBODY:
		return NOT_CARRYING
	var index: int = _post_of(rules.carried())
	if index < 0:
		return NO_POST
	return GrabRules.find_reach_problem(
		player.get_world_3d(),
		player.sync.latest_place(),
		yaw,
		StationPost.find_all(get_tree())[index].seat_place(),
		GameConfig.balance.grab_latency_margin
	)


## Index of the post for that ingredient, or -1.
func _post_of(ingredient_id: int) -> int:
	var posts: Array[StationPost] = StationPost.find_all(get_tree())
	return posts.find_custom(
		func(post: StationPost) -> bool: return post.ingredient == _characters.get(ingredient_id)
	)


## Why that player cannot even try. Nothing changes then.
func _find_rejection(player: PlayerBase) -> StringName:
	# Nobody plays until everybody has loaded.
	if player == null or not player.can_move:
		return NOT_PLAYING
	if not player is Chef:
		return NOT_THE_CHEF
	if rules.carried() != NOBODY:
		return CARRYING
	return WAITING if clock.call() < _waits_until else &""


func _find_miss(chef: PlayerBase, target_id: int, yaw: float) -> StringName:
	var target: PlayerBase = _find_player.call(target_id) if rules.is_free(target_id) else null
	if target == null:
		return NOBODY_THERE
	# The chef is shown a bit in the past, but its last place is already known. The target is
	# used as shown: the chef saw it even later.
	var place: Vector3 = chef.sync.latest_place()
	return GrabRules.find_problem(place, yaw, target, GameConfig.balance.grab_latency_margin)


func _tell_grabbed(ingredient_id: int, captures: int) -> void:
	print("[capture] %d is grabbed, capture %d" % [ingredient_id, captures])
	var players: PackedInt32Array = get_players.call()
	for player_id: int in players:
		notify_ingredient_grabbed.rpc_id(player_id, ingredient_id, captures)


func _tell_placed(ingredient_id: int, post_index: int) -> void:
	print("[capture] %d marinates in the post %d" % [ingredient_id, post_index])
	var players: PackedInt32Array = get_players.call()
	for player_id: int in players:
		notify_ingredient_placed.rpc_id(
			player_id, ingredient_id, post_index, GameConfig.balance.marinate_duration
		)


func _tell_rescued(ingredient_id: int, rescuer_id: int) -> void:
	print("[capture] %d is rescued by %d" % [ingredient_id, rescuer_id])
	var players: PackedInt32Array = get_players.call()
	for player_id: int in players:
		notify_ingredient_rescued.rpc_id(player_id, ingredient_id, rescuer_id)


func _tell_eliminated(ingredient_id: int, reason: StringName) -> void:
	print("[capture] %d is eliminated: %s" % [ingredient_id, reason])
	var players: PackedInt32Array = get_players.call()
	for player_id: int in players:
		notify_ingredient_eliminated.rpc_id(player_id, ingredient_id, reason)
