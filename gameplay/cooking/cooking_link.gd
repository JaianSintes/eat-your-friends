class_name CookingLink
extends Node
## Service of the dishes that the chef cooks (GDD §6.6): it puts the ingredients in an appliance one
## by one, waits, and eats what comes out. An ingredient can throw it away before. Those two are
## uses of an Interactable: every machine does the same when it hears of them.
##
## It lives with the session, like the other links: a message that arrives out of the match is
## ignored without errors.

const PUT_IN: StringName = &"UI_HUD_COOK"
const DOES_NOT_GO: StringName = &"UI_HUD_CANNOT_COOK"
const NOWHERE: int = -1

## Gives the players of the session: who is connected but not accepted hears nothing.
var get_players: Callable = func() -> PackedInt32Array: return PackedInt32Array()
var items: ItemLink
var capture: CaptureLink
var power: PowerLink
## In the order of the level, which is the same in every machine. Empty out of a match.
var appliances: Array[Appliance] = []


func _ready() -> void:
	set_physics_process(false)


## Without light, nothing cooks.
func _physics_process(delta: float) -> void:
	if not power.is_on:
		return
	for index: int in appliances.size():
		if appliances[index].cooking.advance(delta) and multiplayer.is_server():
			print("[cooking] %s is ready" % appliances[index].cooking.recipe)
			for id: int in _everybody():
				notify_dish_cooked.rpc_id(id, index)


## The level is ready, and InteractionLink has not begun.
func begin() -> void:
	finish()
	appliances = Appliance.find_all(get_tree())
	for appliance: Appliance in appliances:
		appliance.start(GameConfig.recipes)
		appliance.interactable.used.connect(_on_used.bind(appliance))
	set_physics_process(true)


func finish() -> void:
	appliances.clear()
	set_physics_process(false)


func is_any_cooking() -> bool:
	return appliances.any(
		func(appliance: Appliance) -> bool:
			return appliance.cooking.status == Cooking.Status.COOKING
	)


## Only on the host: that player uses an object, looking there. False if it does not go in.
func put_in(player: PlayerBase, item: StringName, look: Vector3) -> bool:
	var margin: float = GameConfig.balance.grab_latency_margin
	var yaw: float = atan2(-look.x, -look.z)
	var index: int = _find_index(player, player.sync.latest_place(), yaw, margin)
	if index == NOWHERE or not appliances[index].cooking.accepts(item):
		return false
	print("[cooking] %s goes into the %s" % [item, appliances[index].kind])
	for id: int in _everybody():
		notify_put_in.rpc_id(id, index, item)
	return true


## What the key of the local chef does now with that object, or empty.
func hint(player: PlayerBase, item: StringName) -> StringName:
	var appliance: Appliance = find_in_front_of(player)
	if appliance == null or appliance.cooking.status > Cooking.Status.FILLING or not _is_food(item):
		return &""
	return PUT_IN if appliance.cooking.accepts(item) else DOES_NOT_GO


## The one that the local chef has in front, or null.
func find_in_front_of(player: PlayerBase) -> Appliance:
	var index: int = _find_index(player, player.global_position, player.input.yaw)
	return null if index == NOWHERE else appliances[index]


@rpc("authority", "call_local", "reliable")
func notify_put_in(index: int, item: StringName) -> void:
	var chef: Chef = capture.find_chef() as Chef
	if chef == null or index < 0 or index >= appliances.size():
		return
	var is_express: bool = chef.perks.has(ChefPerks.EXPRESS)
	var balance: BalanceConfig = GameConfig.balance
	var cooking: Cooking = appliances[index].cooking
	cooking.add(item, balance.express_cook_duration if is_express else balance.cook_duration)
	if cooking.status == Cooking.Status.COOKING:
		chef.perks.spend(ChefPerks.EXPRESS)
	appliances[index].show_state()


@rpc("authority", "call_local", "reliable")
func notify_dish_cooked(index: int) -> void:
	if index >= 0 and index < appliances.size():
		appliances[index].cooking.finish()
		appliances[index].show_state()


func _is_food(item: StringName) -> bool:
	return GameConfig.recipes.values().any(
		func(recipe: RecipeData) -> bool: return recipe.ingredients.has(item)
	)


## In disguise it is not a chef.
func _find_index(player: PlayerBase, from: Vector3, yaw: float, margin: float = 0.0) -> int:
	if not Chef.is_seen_as(player):
		return NOWHERE
	var places: Array[Vector3] = []
	for appliance: Appliance in appliances:
		places.append(appliance.reached_place())
	return GrabRules.find_most_centred(player.get_world_3d(), from, yaw, places, margin)


## The chef eats it or takes everything out, or an ingredient throws it away.
func _on_used(player_id: int, appliance: Appliance) -> void:
	var chef: Chef = capture.find_chef() as Chef
	var cooking: Cooking = appliance.cooking
	var recipe: StringName = cooking.recipe
	var was: Cooking.Status = cooking.status
	# The key can be held until just after it starts to cook, or after it is ready.
	var is_the_chef: bool = chef != null and chef.player_id == player_id
	if is_the_chef == (was == Cooking.Status.COOKING):
		return
	cooking.clear()
	appliance.show_state()
	if was == Cooking.Status.READY:
		if capture.rules != null:
			capture.rules.chef.eat(GameConfig.balance.eat_duration)
		chef.eat_dish(Dish.create(recipe), GameConfig.balance.eat_duration)
		EventBus.recipe_eaten.emit(recipe)
	elif was == Cooking.Status.COOKING:
		EventBus.recipe_trashed.emit(player_id, recipe)


func _everybody() -> PackedInt32Array:
	return get_players.call()
