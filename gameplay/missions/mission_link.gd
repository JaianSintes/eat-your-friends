class_name MissionLink
extends Node
## Service of the veteran and its missions (GDD §7.9). To speak to it is like using any other
## object. The host gives the missions, sees when they are done and tells everybody.
##
## It lives with the session, like the other links: a message that arrives out of the match is
## ignored without errors.

## In every machine: the veteran has changed the mission of that player, which was not possible.
signal replaced(player_id: int)
## In every machine: it has nothing else for that player.
signal refused(player_id: int)

## Seconds between two looks at whether the missions are still possible.
const LOOK_EVERY: float = 0.5

## Gives the players of the session: who is connected but not accepted hears nothing.
var get_players: Callable = func() -> PackedInt32Array: return PackedInt32Array()
var items: ItemLink
var uses: UseLink
var capture: CaptureLink
var traps: TrapLink
var cooking: CookingLink

## What this machine knows of each ingredient. Empty out of a match.
var _missions: Dictionary[int, Mission] = {}
var _delivered: Dictionary[int, int] = {}
var _seed: int = 0
## Null out of a match, or if the level has no place for it.
var _veteran: Veteran
## Only on the host.
var _rules: MissionRules
var _until_look: float = 0.0


func _ready() -> void:
	set_physics_process(false)
	EventBus.ingredient_eliminated.connect(forget.unbind(1))
	EventBus.ingredient_escaped.connect(_on_escaped)
	EventBus.player_hit.connect(_on_player_hit)
	EventBus.recipe_trashed.connect(achieve.bind(MissionRules.TRASH_DISH).unbind(1))
	EventBus.power_changed.connect(_on_power_changed.unbind(1))


## Only on the host.
func _physics_process(delta: float) -> void:
	_look_for_the_chef()
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = LOOK_EVERY
		_replace_impossible()


## A match starts to load: the host has drawn that number.
func prepare(random_seed: int) -> void:
	_seed = random_seed


## The objects are in the level, and InteractionLink has not begun.
func begin(level: Node, characters: Dictionary[int, StringName]) -> void:
	finish()
	_veteran = DrawnPlace.put(Veteran.SCENE, Veteran.PLACES, level, _seed) as Veteran
	if _veteran == null:
		return
	_veteran.interactable.can_use = func(_player_id: int) -> bool: return not _veteran.is_hidden
	_veteran.interactable.used.connect(_on_spoken)
	if not multiplayer.is_server():
		return
	var players: Array[int] = characters.keys().filter(
		func(player_id: int) -> bool: return characters[player_id] != GameConfig.CHEF
	)
	_rules = MissionRules.new(GameConfig.missions, players, GameConfig.balance, _seed)
	set_physics_process(true)


## Null out of a match, or if the level has no place for it.
func find_veteran() -> Veteran:
	return _veteran


func finish() -> void:
	_veteran = null
	_rules = null
	_missions.clear()
	_delivered.clear()
	set_physics_process(false)


## It is out of the match. Its missions still count for the others.
func forget(player_id: int) -> void:
	_missions.erase(player_id)
	if _rules != null:
		_rules.forget(player_id)


## Null if it has none.
func mission_of(player_id: int) -> Mission:
	return _missions.get(player_id)


func delivered_by(player_id: int) -> int:
	return _delivered.get(player_id, 0)


## Only on the host: that player has done something that can be a mission.
func achieve(player_id: int, id: StringName) -> void:
	if _rules == null or not _rules.achieve(player_id, id):
		return
	print("[missions] %d has done %s" % [player_id, id])
	for to_id: int in _everybody():
		notify_mission_done.rpc_id(to_id, player_id)


## `id` is empty if the veteran has nothing else for it.
@rpc("authority", "call_local", "reliable")
func notify_mission_given(
	player_id: int, id: StringName, asked: PackedStringArray, is_change: bool
) -> void:
	if _veteran == null:
		return
	if id.is_empty():
		_missions.erase(player_id)
		refused.emit(player_id)
		return
	var objects: Array[StringName] = []
	objects.assign(asked)
	_missions[player_id] = Mission.new(id, objects)
	if id == MissionRules.BRING_SKEWER:
		Skewer.clear_all(items.board)
	if is_change:
		replaced.emit(player_id)


@rpc("authority", "call_local", "reliable")
func notify_mission_done(player_id: int) -> void:
	if _missions.has(player_id):
		_missions[player_id].is_done = true


## `count` are the ones of that player, and `team_count`, the ones of all of them.
@rpc("authority", "call_local", "reliable")
func notify_mission_delivered(player_id: int, count: int, team_count: int) -> void:
	if _veteran == null:
		return
	var mission: Mission = mission_of(player_id)
	if mission != null and mission.id == MissionRules.BRING_SKEWER:
		Skewer.clear_all(items.board)
	_missions.erase(player_id)
	_delivered[player_id] = count
	_veteran.celebrate()
	EventBus.mission_delivered.emit(player_id, count, team_count)


@rpc("authority", "call_local", "reliable")
func notify_veteran_hidden(is_hidden: bool) -> void:
	if _veteran != null:
		_veteran.hide_away(is_hidden)


## Every machine sees it, but only the host answers.
func _on_spoken(player_id: int) -> void:
	_veteran.nod()
	if _rules == null:
		return
	var mission: Mission = _rules.active_of(player_id)
	if mission != null:
		if not mission.is_done and not _take(player_id, mission):
			return
		_rules.deliver(player_id)
		var count: int = _rules.delivered_by(player_id)
		print("[missions] %d delivers %s, its number %d" % [player_id, mission.id, count])
		for id: int in _everybody():
			notify_mission_delivered.rpc_id(id, player_id, count, _rules.team_count())
	_give(player_id, false)


func _give(player_id: int, is_change: bool) -> void:
	var mission: Mission = null
	if _rules.can_have_more(player_id):
		mission = _rules.give(player_id, _is_possible, _exists)
	var id: StringName = &"" if mission == null else mission.id
	var asked: PackedStringArray = []
	if mission != null:
		asked = PackedStringArray(mission.asked)
	print("[missions] %d has to do '%s' %s" % [player_id, id, asked])
	for to_id: int in _everybody():
		notify_mission_given.rpc_id(to_id, player_id, id, asked, is_change)


## What it was asked for, if it carries everything.
func _take(player_id: int, mission: Mission) -> bool:
	if mission.asked.is_empty():
		return false
	var numbers: Array[int] = []
	if mission.id == MissionRules.BRING_SKEWER:
		var number: int = items.board.find_carried(player_id, Skewer.ID)
		var skewer: Skewer = Skewer.of(items.board.find(number))
		if skewer == null or not skewer.missing(mission.asked).is_empty():
			return false
		numbers.append(number)
	else:
		for item: StringName in mission.asked:
			numbers.append(items.board.find_carried(player_id, item))
		if numbers.has(Pockets.NOTHING):
			return false
	for number: int in numbers:
		uses.spend(number)
	return true


func _look_for_the_chef() -> void:
	var chef: PlayerBase = capture.find_chef()
	var place: Vector3 = chef.centre() if Chef.is_seen_as(chef) else Vector3.INF
	# Once inside, it does not come out until the chef has gone.
	var has_to_hide: bool = _veteran.is_near(place) if _veteran.is_hidden else _veteran.sees(place)
	if has_to_hide != _veteran.is_hidden:
		for id: int in _everybody():
			notify_veteran_hidden.rpc_id(id, has_to_hide)


func _replace_impossible() -> void:
	for player_id: int in _rules.players_with_one():
		var mission: Mission = _rules.active_of(player_id)
		if mission.is_done:
			continue
		if not _is_possible(mission.id) or not mission.asked.all(_exists):
			print("[missions] %s is not possible any more" % mission.id)
			_give(player_id, true)


func _is_possible(id: StringName) -> bool:
	match id:
		MissionRules.TRASH_DISH:
			return cooking.is_any_cooking()
		MissionRules.DISABLE_TRAP:
			return traps.is_any_ready()
		MissionRules.EGG_FRIEND:
			return capture.players_in(CaptureRules.Status.FREE).size() > 1
	var data: MissionData = GameConfig.missions[id]
	return data.objects.filter(_exists).size() >= data.asked_count


## A condiment does not come back until the chef takes another one out of its box.
func _exists(id: StringName) -> bool:
	return items.board.items().any(
		func(item: Item) -> bool:
			return item.id == id and (item.status != Item.Status.GONE or item.data.comes_back())
	)


func _on_escaped(player_id: int) -> void:
	if _rules != null:
		_rules.escape(player_id)
	forget(player_id)


func _on_player_hit(player_id: int, item: StringName, thrower_id: int) -> void:
	if player_id == thrower_id or _rules == null:
		return
	var chef: PlayerBase = capture.find_chef()
	var data: ItemData = GameConfig.items[item]
	if chef == null or player_id != chef.player_id:
		if item == &"egg":
			achieve(thrower_id, MissionRules.EGG_FRIEND)
	elif data.does_stun:
		achieve(thrower_id, MissionRules.HIT_CHEF)
	elif data.does_stain():
		achieve(thrower_id, MissionRules.STAIN_CHEF)


func _on_power_changed(is_on: bool, player_id: int) -> void:
	if not is_on:
		achieve(player_id, MissionRules.CUT_POWER)


func _everybody() -> PackedInt32Array:
	return get_players.call()
