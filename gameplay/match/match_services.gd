class_name MatchServices
extends Node
## The services of a match, which live with the session: a message that arrives out of the match
## is ignored without errors. The host decides in them.

## The objects that the players use.
var interaction: InteractionLink = InteractionLink.new()
## Who the chef catches.
var capture: CaptureLink = CaptureLink.new()
## What the chef does to who it has caught.
var dressing: DressingLink = DressingLink.new()
## And how it eats it.
var eating: EatingLink = EatingLink.new()
## How the others defend themselves from it.
var stuns: StunLink = StunLink.new()
## What the ingredients have to do to open the exit.
var tasks: TaskLink = TaskLink.new()
## What the players carry.
var items: ItemLink = ItemLink.new()
## What they do with it.
var uses: UseLink = UseLink.new()
## The ones that the chef puts on the floor.
var traps: TrapLink = TrapLink.new()
## The furniture that opens, and who hides in it.
var hideouts: HideoutLink = HideoutLink.new()
## The fire that they start.
var fire: FireLink = FireLink.new()
## What the chef has against it.
var extinguisher: ExtinguisherLink = ExtinguisherLink.new()
## The light of the level, which they can cut.
var power: PowerLink = PowerLink.new()
## What the chef cooks.
var cooking: CookingLink = CookingLink.new()
## What its dishes give it.
var perks: PerkLink = PerkLink.new()
## The veteran, and what it asks the ingredients for.
var missions: MissionLink = MissionLink.new()
## The skewer that it can ask for.
var skewers: SkewerLink = SkewerLink.new()
## What it gives them for three missions.
var prizes: PrizeLink = PrizeLink.new()
## The door that they open, and who escapes.
var exit: ExitLink = ExitLink.new()
## The way out that only the map and the chef show.
var hatch: HatchLink = HatchLink.new()
## How hungry the chef is.
var hunger: HungerLink = HungerLink.new()
## The last survivor, and what the chef learns at the end.
var finale: FinaleLink = FinaleLink.new()
## What each ingredient can do.
var abilities: AbilityLink = AbilityLink.new()
## How the chef passes itself off as one of them.
var disguise: DisguiseLink = DisguiseLink.new()
## How the chef finds them.
var smell: SmellLink = SmellLink.new()
## The results, and the way back to the lobby.
var ending: MatchEnd = MatchEnd.new()


## The same names in every instance: the RPCs find each other by path.
func _init() -> void:
	for service: Array in [
		[interaction, "Interaction"],
		[capture, "Capture"],
		[dressing, "Dressing"],
		[eating, "Eating"],
		[stuns, "Stuns"],
		[tasks, "Tasks"],
		[items, "Items"],
		[uses, "Uses"],
		[traps, "Traps"],
		[hideouts, "Hideouts"],
		[fire, "Fire"],
		[extinguisher, "Extinguisher"],
		[power, "Power"],
		[cooking, "Cooking"],
		[perks, "Perks"],
		[missions, "Missions"],
		[skewers, "Skewers"],
		[prizes, "Prizes"],
		[exit, "Exit"],
		[hatch, "Hatch"],
		[hunger, "Hunger"],
		[finale, "Finale"],
		[abilities, "Abilities"],
		[disguise, "Disguise"],
		[smell, "Smell"],
		[ending, "Ending"]
	]:
		var node: Node = service[0]
		node.name = service[1]
		add_child(node)
	dressing.capture = capture
	eating.capture = capture
	stuns.capture = capture
	stuns.disguise = disguise
	disguise.capture = capture
	disguise.abilities = abilities
	disguise.hideouts = hideouts
	uses.items = items
	uses.users[ItemData.DRESS] = dressing.dress
	uses.users[ItemData.TRAP] = traps.put
	traps.items = items
	traps.capture = capture
	uses.users[ItemData.ATTACK] = stuns.stab
	uses.hints[ItemData.ATTACK] = stuns.hint
	exit.capture = capture
	finale.capture = capture
	exit.fire = fire
	finale.exit = exit
	finale.fire = fire
	abilities.capture = capture
	abilities.disguise = disguise
	smell.capture = capture
	smell.fire = fire
	uses.users[ItemData.OIL] = fire.pour
	uses.hints[ItemData.OIL] = fire.hint_of_oil
	uses.users[ItemData.BURN] = fire.light
	uses.hints[ItemData.BURN] = fire.hint_of_spark
	extinguisher.items = items
	extinguisher.capture = capture
	extinguisher.fire = fire
	extinguisher.abilities = abilities
	uses.users[ItemData.EXTINGUISH] = extinguisher.use
	uses.hints[ItemData.EXTINGUISH] = extinguisher.hint
	power.items = items
	power.capture = capture
	power.fire = fire
	cooking.items = items
	cooking.capture = capture
	cooking.power = power
	perks.items = items
	perks.capture = capture
	perks.tasks = tasks
	perks.fire = fire
	uses.cook = cooking.put_in
	uses.cook_hint = cooking.hint
	missions.cooking = cooking
	missions.items = items
	missions.uses = uses
	missions.capture = capture
	missions.traps = traps
	skewers.items = items
	skewers.uses = uses
	skewers.missions = missions
	uses.users[ItemData.PIERCE] = skewers.pierce
	uses.hints[ItemData.PIERCE] = skewers.hint
	fire.lit.connect(missions.achieve.bind(MissionRules.START_FIRE))
	traps.disabled.connect(missions.achieve.bind(MissionRules.DISABLE_TRAP))
	hatch.items = items
	hatch.uses = uses
	hatch.exit = exit
	prizes.items = items
	prizes.capture = capture
	prizes.stuns = stuns
	uses.users[ItemData.FILM] = prizes.wrap
	uses.hints[ItemData.FILM] = prizes.hint_of_film
	uses.users[ItemData.PRESERVE] = prizes.preserve
	uses.hints[ItemData.PRESERVE] = prizes.hint_of_preservative
	uses.users[ItemData.BUTTER] = prizes.spread
	uses.hints[ItemData.BUTTER] = prizes.hint_of_butter
	uses.users[ItemData.HAM] = prizes.slash
	uses.hints[ItemData.HAM] = prizes.hint_of_ham_knife
	abilities.tasks = tasks
	abilities.items = items
	tasks.carries = func(id: int, item: StringName) -> bool:
		return items.board.find_carried(id, item) != Pockets.NOTHING
	abilities.exit = exit
	abilities.hatch = hatch
	abilities.missions = missions
	# Before the exit opens.
	tasks.completed.connect(_on_task_completed.unbind(1))
	tasks.completed.connect(exit.show_task)


## `get_players` gives the players of the session: who is not accepted yet hears nothing.
func start(get_players: Callable) -> void:
	interaction.get_players = get_players
	capture.get_players = get_players
	dressing.get_players = get_players
	eating.get_players = get_players
	stuns.get_players = get_players
	tasks.get_players = get_players
	items.get_players = get_players
	uses.get_players = get_players
	traps.get_players = get_players
	hideouts.get_players = get_players
	fire.get_players = get_players
	extinguisher.get_players = get_players
	cooking.get_players = get_players
	perks.get_players = get_players
	missions.get_players = get_players
	skewers.get_players = get_players
	prizes.get_players = get_players
	exit.get_players = get_players
	hunger.get_players = get_players
	finale.get_players = get_players
	abilities.get_players = get_players
	disguise.get_players = get_players
	smell.get_players = get_players
	ending.get_players = get_players


## A match starts to load.
func prepare(
	characters: Dictionary[int, StringName], find_name: Callable, random_seed: int
) -> void:
	ending.prepare(characters, find_name)
	tasks.prepare(random_seed)
	items.prepare(random_seed)
	dressing.prepare(random_seed)
	missions.prepare(random_seed)
	prizes.prepare(random_seed)
	hatch.prepare(random_seed)


## The results are on the screen: nobody plays. The kitchen stays as it is, behind them.
func stop() -> void:
	interaction.finish()
	capture.finish()
	dressing.finish()
	hideouts.finish()
	traps.finish()
	cooking.finish()
	perks.finish()
	missions.finish()
	prizes.finish()
	power.finish()
	extinguisher.finish()
	fire.finish()
	exit.finish()
	hatch.finish()
	hunger.finish()
	finale.finish()
	abilities.finish()
	disguise.finish()
	smell.finish()


func finish() -> void:
	stop()
	tasks.finish()
	items.finish()
	ending.finish()


func forget(player_id: int) -> void:
	interaction.forget(player_id)
	capture.forget(player_id)
	hideouts.forget(player_id)
	traps.forget(player_id)
	missions.forget(player_id)
	prizes.forget(player_id)
	abilities.forget(player_id)
	smell.forget(player_id)


## The fuse stays in its panel.
func _on_task_completed(task: StringName) -> void:
	if task == TaskBoard.FUSE:
		items.board.use_up_all(TaskBoard.FUSE)
