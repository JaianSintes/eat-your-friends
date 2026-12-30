class_name AbilityLink
extends Node
## Service of the abilities (GDD §4.3): an ingredient asks to use its own, and the host decides
## and tells everybody.
##
## It lives with the session, like the other links: a message that arrives out of the match is
## ignored without errors.

## Only in the machine of who asked: there was nothing to use it on.
signal failed

const NOT_PLAYING: StringName = &"not_playing"
const NO_ABILITY: StringName = &"no_ability"
const WAITING: StringName = &"waiting"
const IN_USE: StringName = &"in_use"
const KNOCKED_DOWN: StringName = &"knocked_down"

const SCRIPTS: Dictionary[StringName, GDScript] = {
	&"camouflage": preload("res://abilities/camouflage/camouflage.gd"),
	&"dash": preload("res://abilities/dash/dash.gd"),
	&"roll": preload("res://abilities/roll/roll.gd"),
	&"vision": preload("res://abilities/vision/vision.gd"),
}

## Gives the players of the session.
var get_players: Callable = func() -> PackedInt32Array: return PackedInt32Array()
## What the abilities can look at.
var capture: CaptureLink
var disguise: DisguiseLink
var tasks: TaskLink
var items: ItemLink
var exit: ExitLink
var hatch: HatchLink
var missions: MissionLink
var cooldowns: Cooldowns = Cooldowns.new()
## Gives the PlayerBase of a player, or null.
var find_player: Callable = func(_player_id: int) -> PlayerBase: return null

## The one of each player. Empty out of a match.
var _abilities: Dictionary[int, Ability] = {}


func _ready() -> void:
	set_physics_process(false)
	# Every machine hears it. Whatever it was doing, it is over.
	EventBus.ingredient_grabbed.connect(_end_of.unbind(1))
	EventBus.trap_sprung.connect(_end_of.unbind(1))


func _physics_process(delta: float) -> void:
	cooldowns.advance(delta)


## The players are in the level, and the other services know it.
func begin(player_finder: Callable, characters: Dictionary[int, StringName]) -> void:
	finish()
	find_player = player_finder
	for player_id: int in characters:
		give(player_id, characters[player_id])
	set_physics_process(true)


## In every machine: that player has the ability of that character, if there is one.
func give(player_id: int, character: StringName) -> void:
	var id: StringName = GameConfig.ABILITIES.get(character, &"")
	var body: PlayerBase = find_player.call(player_id)
	if body == null or not SCRIPTS.has(id):
		return
	var ability: Ability = SCRIPTS[id].new()
	ability.name = "Ability"
	ability.body = body
	ability.data = GameConfig.abilities[id]
	ability.link = self
	ability.ended.connect(_on_ended.bind(player_id))
	body.add_child(ability)
	body.ability = ability
	_abilities[player_id] = ability


## The abilities go away with their players. The ones in use end without telling anybody: the
## match is over.
func finish() -> void:
	var left: Array[Ability] = _abilities.values()
	_abilities.clear()
	for ability: Ability in left:
		if is_instance_valid(ability):
			ability.finish()
	cooldowns = Cooldowns.new()
	set_physics_process(false)


## In every machine: that player has none any more. It has left, or it was the chef in disguise.
func forget(player_id: int) -> void:
	if is_instance_valid(_abilities.get(player_id)):
		var ability: Ability = _abilities[player_id]
		ability.finish()
		ability.body.enter_state(&"Idle")
		ability.body.ability = null
		ability.queue_free()
	_abilities.erase(player_id)


## Identifier of the ability of that player, or empty.
func ability_of(player_id: int) -> StringName:
	if not _abilities.has(player_id):
		return &""
	return GameConfig.abilities.find_key(_abilities[player_id].data)


## Null if that player has none.
func find_ability(player_id: int) -> Ability:
	return _abilities.get(player_id)


## The local player presses the key.
func press() -> void:
	var own: Ability = find_ability(multiplayer.get_unique_id())
	if own != null and own.is_active and own.lasts():
		stop()
		return
	request_ability.rpc_id(SessionLink.HOST_ID, 0 if own == null else own.option)


## The local player begins to hold the key of an ability that needs it, or stops. It does not wait
## for the host: nothing has been used yet.
func hold(is_held: bool) -> void:
	var own: Ability = find_ability(multiplayer.get_unique_id())
	if own != null:
		own.prepare(is_held)
		request_ability_hold.rpc_id(SessionLink.HOST_ID, is_held)


## The ability of the local player has ended before its time.
func stop() -> void:
	request_ability_end.rpc_id(SessionLink.HOST_ID)


## Only on the host: a Dash, or something as strong, knocks that player down that way.
func push(player_id: int, direction: Vector3) -> void:
	print("[ability] %d is pushed" % player_id)
	var body: PlayerBase = find_player.call(player_id)
	var dash: AbilityData = GameConfig.abilities[&"dash"]
	var way: Vector3 = direction * dash.push_distance
	var speed: float = dash.distance / dash.duration
	body.sync.grant(way.length() + dash.tumble_distance, dash.knockdown_duration)
	var players: PackedInt32Array = get_players.call()
	for id: int in players:
		notify_pushed.rpc_id(id, player_id, way, speed)


@rpc("any_peer", "call_local", "reliable")
func request_ability(option: int) -> void:
	if not multiplayer.is_server():
		return
	var player_id: int = multiplayer.get_remote_sender_id()
	var rejection: StringName = _find_rejection(player_id)
	if not rejection.is_empty():
		print("[ability] ignored the one of %d: %s" % [player_id, rejection])
		return
	var choice: int = _abilities[player_id].choose(option)
	if choice == Ability.NOTHING:
		notify_ability_failed.rpc_id(player_id)
		return
	print("[ability] %d uses %s" % [player_id, ability_of(player_id)])
	var players: PackedInt32Array = get_players.call()
	for id: int in players:
		notify_ability_activated.rpc_id(id, player_id, choice)


## Only for the others to see that it is getting ready.
@rpc("any_peer", "call_local", "reliable")
func request_ability_hold(is_held: bool) -> void:
	if not multiplayer.is_server():
		return
	var player_id: int = multiplayer.get_remote_sender_id()
	if is_held and not _find_rejection(player_id).is_empty():
		return
	var players: PackedInt32Array = get_players.call()
	for id: int in players:
		if id != player_id:
			notify_ability_hold.rpc_id(id, player_id, is_held)


@rpc("authority", "call_local", "reliable")
func notify_ability_hold(player_id: int, is_held: bool) -> void:
	if _abilities.has(player_id):
		_abilities[player_id].prepare(is_held)


@rpc("any_peer", "call_local", "reliable")
func request_ability_end() -> void:
	if not multiplayer.is_server():
		return
	var player_id: int = multiplayer.get_remote_sender_id()
	if _abilities.has(player_id) and _abilities[player_id].is_active:
		tell_ended(player_id)


## Only on the host.
func tell_ended(player_id: int) -> void:
	var players: PackedInt32Array = get_players.call()
	for id: int in players:
		notify_ability_ended.rpc_id(id, player_id)


@rpc("authority", "call_local", "reliable")
func notify_ability_ended(player_id: int) -> void:
	_end_of(player_id)


@rpc("authority", "call_local", "reliable")
func notify_ability_activated(player_id: int, choice: int) -> void:
	if _abilities.is_empty():
		return
	if not _abilities.has(player_id) or not _abilities[player_id].start(choice):
		print("[ability] ignored %d of %d: it is not valid" % [choice, player_id])
		return
	_abilities[player_id].is_active = true
	if not _abilities[player_id].lasts():
		cooldowns.start(player_id, _abilities[player_id].data.cooldown)
	EventBus.ability_activated.emit(player_id, ability_of(player_id))


## Only for who asked. It costs nothing.
@rpc("authority", "call_local", "reliable")
func notify_ability_failed() -> void:
	if not _abilities.is_empty():
		failed.emit()


@rpc("authority", "call_local", "reliable")
func notify_pushed(player_id: int, way: Vector3, speed: float) -> void:
	var body: PlayerBase = find_player.call(player_id)
	# Out of a match, or captured in the meantime.
	if _abilities.is_empty() or body == null or body.captivity.is_active():
		return
	if not way.is_finite() or way.is_zero_approx() or not is_finite(speed) or speed <= 0.0:
		print("[ability] ignored a push: it is not valid")
		return
	body.knockdown.fall(way, speed)
	body.enter_state(&"Pushed")
	EventBus.ingredient_knocked_down.emit(player_id)


## Why that player cannot use it now, or empty.
func _find_rejection(player_id: int) -> StringName:
	if not disguise.is_free(player_id):
		return NOT_PLAYING
	if not _abilities.has(player_id):
		return NO_ABILITY
	# Nobody plays until everybody has loaded. Who hides in some furniture is free too.
	var body: PlayerBase = _abilities[player_id].body
	if not body.can_move or body.captivity.is_active():
		return NOT_PLAYING
	if body.knockdown.is_active():
		return KNOCKED_DOWN
	if _abilities[player_id].is_active and _abilities[player_id].lasts():
		return IN_USE
	return WAITING if cooldowns.left_of(player_id) > 0.0 else &""


func _end_of(player_id: int) -> void:
	if _abilities.has(player_id):
		_abilities[player_id].finish()


func _on_ended(player_id: int) -> void:
	# It can end when the match is already over.
	if not _abilities.has(player_id):
		return
	var ability: Ability = _abilities[player_id]
	if ability.lasts():
		cooldowns.start(player_id, ability.data.cooldown)
	EventBus.ability_ended.emit(player_id, ability_of(player_id))
