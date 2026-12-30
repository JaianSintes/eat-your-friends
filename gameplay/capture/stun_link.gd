class_name StunLink
extends Node
## Service of the attacks against the chef (GDD §6.5): an ingredient stabs it from near, or hits
## it with a plate. It is stunned for a while, drops everything and lets go who it carries.
##
## It lives with the session, like the other links: a message that arrives out of the match is
## ignored without errors.

const HINT: StringName = &"UI_HUD_ATTACK"
const TOO_TOUGH_HINT: StringName = &"UI_HUD_CANNOT_ATTACK"
const TOO_TOUGH: StringName = &"too_tough"
const NOT_AN_INGREDIENT: StringName = &"not_an_ingredient"
## Places around the chef where who it carried can stand, the first one in front.
const SIDES: int = 8

## Gives the players of the session: who is connected but not accepted hears nothing.
var get_players: Callable = func() -> PackedInt32Array: return PackedInt32Array()
var capture: CaptureLink
var disguise: DisguiseLink

## Gives the PlayerBase of a player, or null.
var _find_player: Callable = func(_player_id: int) -> PlayerBase: return null


## After ItemLink, that creates the objects.
func begin(find_player: Callable, board: ItemBoard) -> void:
	_find_player = find_player
	for item: Item in board.items():
		if item.data.does_stun:
			item.struck.connect(_on_struck)


## Only on the host: that player uses its knife, looking there. False if it is not spent.
func stab(player: PlayerBase, _item: StringName, look: Vector3) -> bool:
	return attack(player, look, GameConfig.balance.chef_stun_duration)


## Only on the host. False if it does not reach the chef.
func attack(player: PlayerBase, look: Vector3, duration: float) -> bool:
	var margin: float = GameConfig.balance.grab_latency_margin
	var yaw: float = atan2(-look.x, -look.z)
	var problem: StringName = _find_problem(player, player.sync.latest_place(), yaw, margin)
	if not problem.is_empty():
		print("[capture] %d cannot stab: %s" % [player.player_id, problem])
		return false
	_hit(duration)
	return true


## What the key of the local player does now with a knife, or empty.
func hint(player: PlayerBase) -> StringName:
	if not Chef.is_seen_as(capture.find_chef()):
		# It would say who it is.
		return &""
	var problem: StringName = _find_problem(player, player.global_position, player.input.yaw)
	if problem == TOO_TOUGH:
		return TOO_TOUGH_HINT
	return HINT if problem.is_empty() else &""


## `freed_id` is who it carried, or nobody, and `place`, where that one stands now. It lasts
## `duration` seconds.
@rpc("authority", "call_local", "reliable")
func notify_chef_stunned(freed_id: int, place: Vector3, duration: float) -> void:
	var chef: Chef = capture.find_chef() as Chef
	if chef == null or not place.is_finite():
		return
	var freed: PlayerBase = _find_player.call(freed_id)
	if freed != null and capture.mark(freed_id, CaptureRules.Status.FREE):
		freed.captivity.be_dropped(place)
	chef.be_stunned(duration)
	EventBus.chef_stunned.emit(chef.player_id, freed_id)


## Why its knife does not reach the chef, or empty.
func _find_problem(
	player: PlayerBase, from: Vector3, yaw: float, margin: float = 0.0
) -> StringName:
	var chef: PlayerBase = capture.find_chef()
	if chef == null or player == chef:
		return NOT_AN_INGREDIENT
	var reach: float = GameConfig.balance.knife_range
	var world: World3D = player.get_world_3d()
	# Also from the top of the furniture.
	var lowest: float = -GameConfig.balance.grab_max_height
	var problem: StringName = GrabRules.find_reach_problem(
		world, from, yaw, chef.centre(), margin, reach, lowest
	)
	var is_useless: bool = _is_tough(chef) and Chef.is_seen_as(chef)
	return TOO_TOUGH if problem.is_empty() and is_useless else problem


## Its dish: nothing of what they use against it stuns it.
func _is_tough(chef: PlayerBase) -> bool:
	return (chef as Chef).perks.has(ChefPerks.TOUGH)


## Only on the host: something has reached the chef. Its Disguise ends in any case.
func _hit(duration: float) -> void:
	disguise.take_off()
	if not _is_tough(capture.find_chef()):
		_stun(duration)


## Every machine sees it, but only the host tells it.
func _on_struck(_place: Vector3, _normal: Vector3, victim_id: int) -> void:
	var chef: PlayerBase = capture.find_chef()
	if multiplayer.is_server() and chef != null and chef.player_id == victim_id:
		_hit(GameConfig.balance.chef_stun_duration)


## Only on the host.
func _stun(duration: float) -> void:
	var freed_id: int = capture.rules.stun_chef(duration)
	var place: Vector3 = Vector3.ZERO
	var freed: PlayerBase = _find_player.call(freed_id)
	if freed != null:
		place = _find_place(capture.find_chef(), freed)
	print("[capture] the chef is stunned, and lets go %d" % freed_id)
	var players: PackedInt32Array = get_players.call()
	for id: int in players:
		notify_chef_stunned.rpc_id(id, freed_id, place, duration)


## At the feet of the chef: in front of it, or around it if there is no room.
func _find_place(chef: PlayerBase, freed: PlayerBase) -> Vector3:
	var feet: Vector3 = chef.sync.latest_place()
	var middle: Vector3 = feet + Vector3.UP * freed.data.body_height_crouched * 0.5
	var distance: float = chef.data.body_radius + freed.data.body_radius
	var ground: ItemGround = ItemGround.new(chef.get_world_3d())
	for index: int in SIDES:
		var turn: float = chef.head().rotation.y + TAU * index / SIDES
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, turn) * distance
		var place: Vector3 = ground.find_landing(ground.find_room(middle, way))
		if freed.probe.fits_at(place):
			return place
	return feet
