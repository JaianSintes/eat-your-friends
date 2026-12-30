class_name DisguiseLink
extends Node
## Service of the Disguise of the chef (GDD §5.6): for a while it looks like one of the ingredients,
## moves like it and uses its ability. The host says when it begins, when it ends and where the
## chef stands then.
##
## It lives with the session, like the other links: a message that arrives out of the match is
## ignored without errors.

const NOT_THE_CHEF: StringName = &"not_the_chef"
const NO_DISGUISE: StringName = &"no_disguise"
const BUSY: StringName = &"busy"
const NOT_FREE: StringName = &"not_free"

## Gives the players of the session: who is connected but not accepted hears nothing.
var get_players: Callable = func() -> PackedInt32Array: return PackedInt32Array()
var capture: CaptureLink
var abilities: AbilityLink
var hideouts: HideoutLink
## Seconds that it lasts yet, in this machine.
var left: float = 0.0

## Gives the PlayerBase of a player, or null.
var _find_player: Callable = func(_player_id: int) -> PlayerBase: return null


func _ready() -> void:
	set_physics_process(false)
	EventBus.ingredient_grabbed.connect(take_off.unbind(2))


func _physics_process(delta: float) -> void:
	left = maxf(left - delta, 0.0)
	if left <= 0.0:
		take_off()


func begin(find_player: Callable) -> void:
	finish()
	_find_player = find_player


## The match is over. Who is in disguise stays like that, behind the results.
func finish() -> void:
	left = 0.0
	set_physics_process(false)


## The players that the chef can pass itself off as: the ones that are free.
func options() -> Array[int]:
	return capture.players_in(CaptureRules.Status.FREE)


## Whether it plays and nobody has it: the ingredients, and the chef while it looks like one.
func is_free(player_id: int) -> bool:
	return capture.rules != null and player_id in free_players()


## Only on the host. The ones of `is_free`.
func free_players() -> Array[int]:
	var free: Array[int] = capture.rules.free_players()
	var chef: Chef = capture.find_chef() as Chef
	if chef != null and chef.is_masked():
		free.append(chef.player_id)
	return free


## The local chef has chosen that player.
func ask(player_id: int) -> void:
	request_disguise.rpc_id(SessionLink.HOST_ID, player_id)


## Only on the host: it is the chef again. False if it already was.
func take_off() -> bool:
	var chef: Chef = capture.find_chef() as Chef
	if not multiplayer.is_server() or chef == null or not chef.is_masked():
		return false
	var data: CharacterData = GameConfig.characters[GameConfig.CHEF]
	var place: Vector3 = ChefPlace.find(chef.get_world_3d(), data, chef.sync.latest_place())
	print("[disguise] the chef is the chef again")
	var players: PackedInt32Array = get_players.call()
	for id: int in players:
		notify_disguise_ended.rpc_id(id, place)
	return true


@rpc("any_peer", "call_local", "reliable")
func request_disguise(imitated_id: int) -> void:
	if not multiplayer.is_server():
		return
	var player_id: int = multiplayer.get_remote_sender_id()
	var player: PlayerBase = _find_player.call(player_id)
	var problem: StringName = _find_problem(player as Chef, imitated_id)
	if not problem.is_empty():
		print("[disguise] ignored the one of %d: %s" % [player_id, problem])
		return
	print("[disguise] the chef looks like %d" % imitated_id)
	var players: PackedInt32Array = get_players.call()
	for id: int in players:
		notify_disguised.rpc_id(id, imitated_id)


@rpc("authority", "call_local", "reliable")
func notify_disguised(imitated_id: int) -> void:
	var chef: Chef = capture.find_chef() as Chef
	var imitated: PlayerBase = _find_player.call(imitated_id)
	if chef == null or imitated == null or imitated is Chef or chef.is_masked():
		return
	chef.perks.spend(ChefPerks.DISGUISE)
	chef.put_mask_on(imitated)
	chef.sync.restart(chef.sync.latest_place())
	var character: StringName = GameConfig.characters.find_key(imitated.data)
	abilities.give(chef.player_id, character)
	hideouts.let_through(chef, true)
	left = GameConfig.balance.chef_disguise_duration
	set_physics_process(true)
	EventBus.chef_disguised.emit(chef.player_id, imitated_id)


@rpc("authority", "call_local", "reliable")
func notify_disguise_ended(place: Vector3) -> void:
	var chef: Chef = capture.find_chef() as Chef
	if chef == null or not chef.is_masked() or not place.is_finite():
		return
	finish()
	abilities.forget(chef.player_id)
	hideouts.let_through(chef, false)
	chef.take_mask_off(place)
	EventBus.chef_unmasked.emit(chef.player_id)


## Why it cannot, or empty.
func _find_problem(chef: Chef, imitated_id: int) -> StringName:
	# Nobody plays until everybody has loaded.
	if capture.rules == null or chef == null or not chef.can_move:
		return NOT_THE_CHEF
	if chef.is_masked() or not chef.perks.has(ChefPerks.DISGUISE):
		return NO_DISGUISE
	if chef.is_busy() or chef.smell.is_active or capture.rules.carried() != CaptureLink.NOBODY:
		return BUSY
	return &"" if capture.rules.is_free(imitated_id) else NOT_FREE
