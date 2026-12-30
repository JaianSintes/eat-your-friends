class_name PerkLink
extends Node
## Service of what the dishes give to the chef (GDD §6.6). Every machine hears which ones it eats,
## so there is only a message for the trap, which appears where the host says. The ones that only
## change what somebody can do are asked where that is decided, with `Chef.perks`.
##
## It lives with the session, like the other links: a message that arrives out of the match is
## ignored without errors.

const TRAP: StringName = &"trap"

## Gives the players of the session: who is connected but not accepted hears nothing.
var get_players: Callable = func() -> PackedInt32Array: return PackedInt32Array()
var items: ItemLink
var capture: CaptureLink
var tasks: TaskLink
var fire: FireLink

## The number of the third trap. Nothing out of a match.
var _trap: int = Pockets.NOTHING
var _stoves: Array[Stove] = []


func _ready() -> void:
	EventBus.recipe_eaten.connect(_on_recipe_eaten)
	EventBus.fire_stage_changed.connect(_renew_stoves.unbind(1))


## For ItemLink: a trap that is nowhere until the chef gets it.
static func spots() -> Array[ItemSpot]:
	return [ItemSpot.new(TRAP, Transform3D.IDENTITY)]


## After TrapLink, and InteractionLink has not begun.
func begin() -> void:
	finish()
	# The drawn ones come after it.
	_trap = items.board.items().find_custom(func(item: Item) -> bool: return item.id == TRAP) + 1
	items.board.use_up(_trap)
	_stoves = Stove.find_all(get_tree())
	for stove: Stove in _stoves:
		stove.smother.used.connect(_on_smothered.unbind(1))


func finish() -> void:
	_trap = Pockets.NOTHING
	_stoves.clear()


## At its feet if it has no room for it.
@rpc("authority", "call_local", "reliable")
func notify_trap_given(place: Vector3) -> void:
	var chef: PlayerBase = capture.find_chef()
	if chef != null and place.is_finite() and items.board.put_back(_trap, place):
		items.board.give(_trap, chef.player_id)


func _on_recipe_eaten(recipe: StringName) -> void:
	var chef: Chef = capture.find_chef() as Chef
	if chef == null or not chef.perks.add(recipe):
		return
	match recipe:
		ChefPerks.QUICK_MARINADE:
			if capture.rules != null:
				capture.rules.marinate_duration = GameConfig.balance.quick_marinade_duration
		ChefPerks.THIRD_TRAP:
			_give_trap(chef)
		ChefPerks.SNITCH:
			for object: TaskObject in tasks.objects():
				object.is_heard_anywhere = chef.is_local
		ChefPerks.MORE_SLOTS:
			var pockets: Pockets = items.board.pockets_of(chef.player_id)
			pockets.grow(GameConfig.balance.sous_croissant_item_slots)
		ChefPerks.FIREPROOF:
			_renew_stoves()


## Only on the host.
func _give_trap(chef: Chef) -> void:
	if not multiplayer.is_server():
		return
	var players: PackedInt32Array = get_players.call()
	for id: int in players:
		notify_trap_given.rpc_id(id, chef.sync.latest_place())


## With its hands, only the one that burns.
func _renew_stoves() -> void:
	var chef: Chef = capture.find_chef() as Chef
	var is_fireproof: bool = chef != null and chef.perks.has(ChefPerks.FIREPROOF)
	for stove: Stove in _stoves:
		stove.let_smother(is_fireproof and stove == fire.burning_stove())


## Every machine hears it, but only the host puts it out.
func _on_smothered() -> void:
	if multiplayer.is_server():
		fire.put_out()
