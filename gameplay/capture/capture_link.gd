class_name CaptureLink
extends Node
## Service of the captures (GDD §5.2 and §6): the chef catches the ingredients and places them, and
## the others rescue them. DressingLink does what goes in between. A player asks, and the host
## decides and tells everybody.
##
## It lives with the session: a message that arrives out of a match is ignored without errors.

const NOBODY: int = 0
const NOT_PLAYING: StringName = &"not_playing"
const NOT_THE_CHEF: StringName = &"not_the_chef"
const CARRYING: StringName = &"carrying"
const NOT_CARRYING: StringName = &"not_carrying"
const NO_POST: StringName = &"no_post"

## Gives the players of the session: who is connected but not accepted hears nothing.
var get_players: Callable = func() -> PackedInt32Array: return PackedInt32Array()
## Only on the host, and only during a match.
var rules: CaptureRules

## Gives the PlayerBase of a player, or null.
var _find_player: Callable = func(_player_id: int) -> PlayerBase: return null
## Character of each player.
var _characters: Dictionary[int, StringName] = {}
## Status of each ingredient, as this machine knows it. Empty out of a match.
var _statuses: Dictionary[int, CaptureRules.Status] = {}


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
		var balance: BalanceConfig = GameConfig.balance
		rules = CaptureRules.new(
			balance.marinate_duration, limits, balance.eat_duration, balance.butter_grace_time
		)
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


## That player has left the session.
func forget(player_id: int) -> void:
	_statuses.erase(player_id)
	if rules != null:
		rules.forget(player_id)


## The local chef presses the key: to place who it carries, or to grab somebody. It chooses with
## what it sees, and the host checks it. Without anybody within reach, nothing happens.
func press(chef: Chef) -> void:
	var carried: Array[int] = players_in(CaptureRules.Status.CARRIED)
	if not carried.is_empty():
		var post: StationPost = StationPost.find_in_front_of(
			chef, chef.global_position, chef.input.yaw
		)
		if post != null and post.ingredient == _characters[carried[0]]:
			request_place.rpc_id(SessionLink.HOST_ID, chef.input.yaw)
		return
	var prey: int = find_prey(chef)
	if prey != NOBODY:
		request_grab.rpc_id(SessionLink.HOST_ID, prey, chef.input.yaw)


## Who the local chef would grab now, or NOBODY.
func find_prey(chef: Chef) -> int:
	var free: Array[PlayerBase] = []
	for player_id: int in players_in(CaptureRules.Status.FREE):
		var body: PlayerBase = _find_player.call(player_id)
		if body != null and not body.captivity.is_sheltered:
			free.append(body)
	var prey: PlayerBase = GrabRules.find_target(chef.global_position, chef.input.yaw, free)
	return NOBODY if prey == null else prey.player_id


## A grab that catches nobody costs nothing: the chef can try again at once.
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
	var target: PlayerBase = _find_player.call(target_id) if rules.is_free(target_id) else null
	var problem: StringName = GrabRules.find_miss(chef, yaw, target)
	if problem.is_empty():
		rules.grab(target_id)
	else:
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
	var index: int = _post_of(ingredient_id)
	print("[capture] %d is placed in the post %d" % [ingredient_id, index])
	var time: float = rules.remaining_of(ingredient_id)
	for id: int in _everybody():
		notify_ingredient_placed.rpc_id(id, ingredient_id, index, time)


@rpc("authority", "call_local", "reliable")
func notify_ingredient_grabbed(player_id: int, captures: int) -> void:
	if not mark(player_id, CaptureRules.Status.CARRIED):
		return
	var ingredient: PlayerBase = _find_player.call(player_id)
	if ingredient != null:
		ingredient.captivity.be_carried(find_chef())
	EventBus.ingredient_grabbed.emit(player_id, captures)


## `post_index` is the place of its post in the order of the level, and `duration`, the seconds that
## it marinates, or 0 if its dressing is not complete.
@rpc("authority", "call_local", "reliable")
func notify_ingredient_placed(player_id: int, post_index: int, duration: float) -> void:
	var posts: Array[StationPost] = StationPost.find_all(get_tree())
	if post_index < 0 or post_index >= posts.size():
		print("[capture] ignored the post %d: there is none" % post_index)
		return
	if not mark(player_id, CaptureRules.Status.PLACED):
		return
	var ingredient: PlayerBase = _find_player.call(player_id)
	if ingredient != null:
		ingredient.captivity.be_placed(posts[post_index].seat_place())
	EventBus.ingredient_placed.emit(player_id, post_index)
	if duration > 0.0:
		show_marinating(player_id, duration)


func show_marinating(player_id: int, duration: float) -> void:
	if mark(player_id, CaptureRules.Status.MARINATING):
		EventBus.marinating_started.emit(player_id, _post_of(player_id), duration)


## It appears in front of its post.
@rpc("authority", "call_local", "reliable")
func notify_ingredient_rescued(player_id: int, rescuer_id: int) -> void:
	if not mark(player_id, CaptureRules.Status.FREE):
		return
	var ingredient: PlayerBase = _find_player.call(player_id)
	var post_index: int = _post_of(player_id)
	if ingredient != null and post_index >= 0:
		var post: StationPost = StationPost.find_all(get_tree())[post_index]
		ingredient.captivity.be_released(post.global_position)
	EventBus.ingredient_rescued.emit(player_id, rescuer_id)


@rpc("authority", "call_local", "reliable")
func notify_ingredient_eliminated(player_id: int, reason: StringName) -> void:
	if not mark(player_id, CaptureRules.Status.ELIMINATED):
		return
	var ingredient: PlayerBase = _find_player.call(player_id)
	if ingredient != null:
		ingredient.captivity.be_out(Captivity.ELIMINATED)
	EventBus.ingredient_eliminated.emit(player_id, reason)


func players_in(status: CaptureRules.Status) -> Array[int]:
	return _statuses.keys().filter(func(id: int) -> bool: return _statuses[id] == status)


func _everybody() -> PackedInt32Array:
	return get_players.call()


func find_chef() -> PlayerBase:
	var player_id: Variant = _characters.find_key(GameConfig.CHEF)
	return null if player_id == null else _find_player.call(player_id)


## False if it is not an ingredient. Out of a match nobody is: it can arrive before or after it.
func mark(player_id: int, status: CaptureRules.Status) -> bool:
	var is_ingredient: bool = _characters.get(player_id, GameConfig.CHEF) != GameConfig.CHEF
	if is_ingredient:
		_statuses[player_id] = status
	elif not _characters.is_empty():
		print("[capture] ignored the state of %d: it is not an ingredient" % player_id)
	return is_ingredient


## Only a free ingredient, and only while somebody is in that post.
func _can_rescue(player_id: int, ingredient: StringName) -> bool:
	return (
		_statuses.get(player_id) == CaptureRules.Status.FREE and find_in_post(ingredient) != NOBODY
	)


## Who is in the post of that ingredient, or NOBODY.
func find_in_post(ingredient: StringName) -> int:
	for player_id: int in _statuses:
		if _statuses[player_id] in CaptureRules.IN_POST and _characters[player_id] == ingredient:
			return player_id
	return NOBODY


func status_of(player_id: int) -> CaptureRules.Status:
	return _statuses.get(player_id, CaptureRules.Status.ELIMINATED)


## Every machine hears it, but only the host has the rules.
func _on_rescue_held(rescuer_id: int, ingredient: StringName) -> void:
	var player_id: int = find_in_post(ingredient)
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
	return &"" if rules.carried() == NOBODY else CARRYING


func _tell_grabbed(ingredient_id: int, captures: int) -> void:
	print("[capture] %d is grabbed, capture %d" % [ingredient_id, captures])
	for player_id: int in _everybody():
		notify_ingredient_grabbed.rpc_id(player_id, ingredient_id, captures)


func _tell_rescued(ingredient_id: int, rescuer_id: int) -> void:
	print("[capture] %d is rescued by %d" % [ingredient_id, rescuer_id])
	for player_id: int in _everybody():
		notify_ingredient_rescued.rpc_id(player_id, ingredient_id, rescuer_id)


func _tell_eliminated(ingredient_id: int, reason: StringName) -> void:
	print("[capture] %d is eliminated: %s" % [ingredient_id, reason])
	for player_id: int in _everybody():
		notify_ingredient_eliminated.rpc_id(player_id, ingredient_id, reason)
