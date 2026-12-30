class_name EatingLink
extends Node
## Service of the meals (GDD §6.1): the chef eats a dish that is ready, or who has reached its last
## capture. The rules decide who is eaten, and here everybody sees it.
##
## It lives with the session, like the other links: a message that arrives out of the match is
## ignored without errors.

const NOT_THE_CHEF: StringName = &"not_the_chef"
const NO_DISH: StringName = &"no_dish"
const BUSY: StringName = &"busy"

## Gives the players of the session: who is connected but not accepted hears nothing.
var get_players: Callable = func() -> PackedInt32Array: return PackedInt32Array()
var capture: CaptureLink

## Gives the PlayerBase of a player, or null.
var _find_player: Callable = func(_player_id: int) -> PlayerBase: return null


func _ready() -> void:
	EventBus.dish_ready.connect(_show_domes.unbind(1))
	EventBus.ingredient_rescued.connect(_show_domes.unbind(2))
	EventBus.ingredient_eliminated.connect(_show_domes.unbind(2))


## After CaptureLink, that creates the rules in the host.
func begin(find_player: Callable) -> void:
	_find_player = find_player
	if capture.rules != null:
		capture.rules.eaten.connect(_tell_eaten)


## The local chef presses its key: to eat what it has in front, or for its captures. Who is free
## and within reach comes first: it could rescue the dish.
func press(chef: Chef) -> void:
	if capture.find_prey(chef) == CaptureLink.NOBODY and find_dish(chef) != CaptureLink.NOBODY:
		request_eat.rpc_id(SessionLink.HOST_ID, chef.input.yaw)
	else:
		capture.press(chef)


## Who the key of the local chef is for now, to grab it or to eat it, or NOBODY.
func find_target(chef: Chef) -> int:
	var prey: int = capture.find_prey(chef)
	return find_dish(chef) if prey == CaptureLink.NOBODY else prey


## Whose dish is ready in front of the local chef, or NOBODY. Not with its arms full, nor in
## disguise.
func find_dish(chef: Chef) -> int:
	if chef.is_masked() or not capture.players_in(CaptureRules.Status.CARRIED).is_empty():
		return CaptureLink.NOBODY
	return _dish_in(StationPost.find_in_front_of(chef, chef.global_position, chef.input.yaw))


@rpc("any_peer", "call_local", "reliable")
func request_eat(yaw: float) -> void:
	if not multiplayer.is_server():
		return
	var player_id: int = multiplayer.get_remote_sender_id()
	var player: PlayerBase = _find_player.call(player_id)
	var problem: StringName = _eat(player, yaw)
	if not problem.is_empty():
		print("[capture] %d cannot eat: %s" % [player_id, problem])


## The chef starts to eat it. Its elimination comes just after.
@rpc("authority", "call_local", "reliable")
func notify_ingredient_eaten(player_id: int) -> void:
	var chef: Chef = capture.find_chef() as Chef
	var prey: PlayerBase = _find_player.call(player_id)
	if chef != null and prey != null:
		chef.eat(prey.data, GameConfig.balance.eat_duration)
	EventBus.ingredient_eaten.emit(player_id)


## Why it cannot, or empty.
func _eat(player: PlayerBase, yaw: float) -> StringName:
	if capture.rules == null or not Chef.is_seen_as(player):
		return NOT_THE_CHEF
	var margin: float = GameConfig.balance.grab_latency_margin
	var place: Vector3 = player.sync.latest_place()
	var dish: int = _dish_in(StationPost.find_in_front_of(player, place, yaw, margin))
	if dish == CaptureLink.NOBODY:
		return NO_DISH
	return &"" if capture.rules.eat(dish) else BUSY


func _dish_in(post: StationPost) -> int:
	if post == null:
		return CaptureLink.NOBODY
	var player_id: int = capture.find_in_post(post.ingredient)
	var is_ready: bool = capture.status_of(player_id) == CaptureRules.Status.READY
	return player_id if is_ready else CaptureLink.NOBODY


func _tell_eaten(player_id: int) -> void:
	print("[capture] the chef eats %d" % player_id)
	var players: PackedInt32Array = get_players.call()
	for id: int in players:
		notify_ingredient_eaten.rpc_id(id, player_id)


func _show_domes() -> void:
	for post: StationPost in StationPost.find_all(get_tree()):
		post.dome.set_raised(_dish_in(post) != CaptureLink.NOBODY)
