class_name DressingLink
extends Node
## Service of the dressing (GDD §6.1): the chef uses its condiments on who it has placed, and when
## it has all of its own it begins to marinate, until the dish is ready.
##
## It lives with the session, like the other links: a message that arrives out of the match is
## ignored without errors.

const NOT_THE_CHEF: StringName = &"not_the_chef"
const NOBODY_THERE: StringName = &"nobody_there"
const NOT_NEEDED: StringName = &"not_needed"

## Gives the players of the session: who is connected but not accepted hears nothing.
var get_players: Callable = func() -> PackedInt32Array: return PackedInt32Array()
var capture: CaptureLink
## The same in every machine.
var dressings: Dressings = Dressings.new()

var _seed: int = 0


## A match starts to load: the host has drawn that number.
func prepare(random_seed: int) -> void:
	_seed = random_seed


## After CaptureLink: the host gives the dressings to its rules.
func begin(characters: Dictionary[int, StringName]) -> void:
	var ingredients: Array[int] = characters.keys().filter(
		func(id: int) -> bool: return characters[id] != GameConfig.CHEF
	)
	var condiments: Array[StringName] = GameConfig.items.keys().filter(
		func(id: StringName) -> bool: return GameConfig.items[id].use == ItemData.DRESS
	)
	var count: int = GameConfig.balance.dressing_condiment_count
	dressings = Dressings.draw(_seed, ingredients, condiments, count)
	if capture.rules != null:
		capture.rules.dressings = dressings
		capture.rules.dish_ready.connect(_tell_ready)


func finish() -> void:
	dressings = Dressings.new()


## Only on the host: that player uses a condiment, looking there. False if it is not spent.
func dress(player: PlayerBase, condiment: StringName, look: Vector3) -> bool:
	var problem: StringName = _dress(player, condiment, atan2(-look.x, -look.z))
	if not problem.is_empty():
		print("[capture] %d cannot dress with %s: %s" % [player.player_id, condiment, problem])
	return problem.is_empty()


## The ones that it still needs, for who is in a post.
@rpc("authority", "call_local", "reliable")
func notify_ingredient_dressed(player_id: int, condiment: StringName, duration: float) -> void:
	dressings.apply(player_id, condiment)
	if duration > 0.0:
		capture.show_marinating(player_id, duration)


@rpc("authority", "call_local", "reliable")
func notify_dish_ready(player_id: int) -> void:
	if capture.mark(player_id, CaptureRules.Status.READY):
		EventBus.dish_ready.emit(player_id)


## Why it cannot, or empty.
func _dress(player: PlayerBase, condiment: StringName, yaw: float) -> StringName:
	if capture.rules == null or not Chef.is_seen_as(player):
		return NOT_THE_CHEF
	var margin: float = GameConfig.balance.grab_latency_margin
	var place: Vector3 = player.sync.latest_place()
	var post: StationPost = StationPost.find_in_front_of(player, place, yaw, margin)
	var player_id: int = CaptureLink.NOBODY
	if post != null:
		player_id = capture.find_in_post(post.ingredient)
	if player_id == CaptureLink.NOBODY:
		return NOBODY_THERE
	if not capture.rules.dress(player_id, condiment):
		return NOT_NEEDED
	var duration: float = capture.rules.remaining_of(player_id)
	print("[capture] %d is dressed with %s" % [player_id, condiment])
	for id: int in _everybody():
		notify_ingredient_dressed.rpc_id(id, player_id, condiment, duration)
	return &""


func _tell_ready(player_id: int) -> void:
	print("[capture] the dish of %d is ready" % player_id)
	for id: int in _everybody():
		notify_dish_ready.rpc_id(id, player_id)


func _everybody() -> PackedInt32Array:
	return get_players.call()
