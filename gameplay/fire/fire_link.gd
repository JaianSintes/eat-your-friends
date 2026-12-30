class_name FireLink
extends Node
## Service of the fire (GDD §7.7): an ingredient pours oil on a stove and lights it. With the time
## the smoke blinds the chef, and the alarm does not let it hear anything else.
##
## It lives with the session, like the other links: a message that arrives out of the match is
## ignored without errors.

## Only on the host: that player has started a fire.
signal lit(player_id: int)

const POUR: StringName = &"UI_HUD_OIL_POUR"
const LIGHT: StringName = &"UI_HUD_FIRE_LIGHT"
const NO_OIL: StringName = &"UI_HUD_CANNOT_LIGHT_DRY"
const TOO_SOON: StringName = &"UI_HUD_CANNOT_LIGHT_YET"
const NO_POWER: StringName = &"UI_HUD_CANNOT_LIGHT_POWER"

## Gives the players of the session: who is connected but not accepted hears nothing.
var get_players: Callable = func() -> PackedInt32Array: return PackedInt32Array()
## Without light the stoves do not burn. PowerLink says it.
var has_power: bool = true

## Null out of a match.
var _rules: FireRules
var _stoves: Array[Stove] = []


func _ready() -> void:
	set_physics_process(false)


## In every machine: each one counts the time of the fire.
func _physics_process(delta: float) -> void:
	_rules.advance(delta)


## The level is ready.
func begin() -> void:
	finish()
	_stoves = Stove.find_all(get_tree())
	_rules = FireRules.new(GameConfig.balance)
	_rules.stage_changed.connect(_on_stage_changed)
	set_physics_process(true)


func finish() -> void:
	if _rules != null:
		_rules.put_out()
	_rules = null
	_stoves.clear()
	set_physics_process(false)


func stage() -> StringName:
	return FireRules.OUT if _rules == null else _rules.stage


## The chef hears nothing else, smells only the fire and gets no positions.
func is_alarm_on() -> bool:
	return stage() == FireRules.ALARM


func has_burnt_long() -> bool:
	return _rules != null and _rules.has_burnt_long()


## Null without a fire.
func burning_stove() -> Stove:
	var is_burning: bool = _rules != null and _rules.is_burning()
	return _stoves[_rules.stove] if is_burning else null


## Only on the host: that player uses its oil, looking there. False if it is not spent.
func pour(player: PlayerBase, _item: StringName, look: Vector3) -> bool:
	var index: int = _find_stove_of(player, look)
	if index == FireRules.NOWHERE or _rules.has_oil(index) or index == _rules.stove:
		return false
	print("[fire] %d pours oil on the stove %d" % [player.player_id, index])
	for id: int in _everybody():
		notify_oil_poured.rpc_id(id, index)
	return true


## Only on the host: the same with something that burns.
func light(player: PlayerBase, _item: StringName, look: Vector3) -> bool:
	var index: int = _find_stove_of(player, look)
	if index == FireRules.NOWHERE or not _rules.has_oil(index) or not _can_start():
		return false
	print("[fire] %d lights the stove %d" % [player.player_id, index])
	for id: int in _everybody():
		notify_fire_started.rpc_id(id, index)
	lit.emit(player.player_id)
	return true


## Only on the host. Nothing happens without a fire.
func put_out() -> void:
	if stage() == FireRules.OUT:
		return
	print("[fire] out")
	for id: int in _everybody():
		notify_fire_put_out.rpc_id(id)


## What the key of the local player does now with the oil, or empty.
func hint_of_oil(player: PlayerBase) -> StringName:
	var index: int = _find_stove(player, player.global_position, player.input.yaw)
	var can_pour: bool = index != FireRules.NOWHERE and index != _rules.stove
	return POUR if can_pour and not _rules.has_oil(index) else &""


## The same with something that burns, or why it does not.
func hint_of_spark(player: PlayerBase) -> StringName:
	var index: int = _find_stove(player, player.global_position, player.input.yaw)
	if index == FireRules.NOWHERE or _rules.is_burning():
		return &""
	if not has_power:
		return NO_POWER
	if _rules.wait_left > 0.0:
		return TOO_SOON
	return LIGHT if _rules.has_oil(index) else NO_OIL


@rpc("authority", "call_local", "reliable")
func notify_oil_poured(index: int) -> void:
	if _is_stove(index) and _rules.pour(index):
		_stoves[index].show_oil(true)


@rpc("authority", "call_local", "reliable")
func notify_fire_started(index: int) -> void:
	if _is_stove(index) and _rules.light(index):
		_stoves[index].show_oil(false)
		_stoves[index].show_fire(true)


@rpc("authority", "call_local", "reliable")
func notify_fire_put_out() -> void:
	if _rules != null:
		_rules.put_out()


## Out of a match there is none.
func _is_stove(index: int) -> bool:
	return index >= 0 and index < _stoves.size()


func _can_start() -> bool:
	return has_power and not _rules.is_burning() and is_zero_approx(_rules.wait_left)


func _find_stove_of(player: PlayerBase, look: Vector3) -> int:
	var margin: float = GameConfig.balance.grab_latency_margin
	return _find_stove(player, player.sync.latest_place(), atan2(-look.x, -look.z), margin)


## The one that it has in front, as the chef reaches a post. The chef starts no fires.
func _find_stove(player: PlayerBase, from: Vector3, yaw: float, margin: float = 0.0) -> int:
	if _rules == null or player is Chef:
		return FireRules.NOWHERE
	var places: Array[Vector3] = []
	for stove: Stove in _stoves:
		places.append(stove.reached_place())
	return GrabRules.find_most_centred(player.get_world_3d(), from, yaw, places, margin)


func _on_stage_changed(new_stage: StringName) -> void:
	if new_stage == FireRules.OUT:
		for stove: Stove in _stoves:
			stove.show_fire(false)
	EventBus.fire_stage_changed.emit(new_stage)


func _everybody() -> PackedInt32Array:
	return get_players.call()
