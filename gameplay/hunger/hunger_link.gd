class_name HungerLink
extends Node
## Service of the hunger (GDD §5.4): the host counts the time of the match and tells everybody
## each phase of the chef.
##
## It lives with the session, like the other links: a message that arrives out of the match is
## ignored without errors.

## Gives the players of the session.
var get_players: Callable = func() -> PackedInt32Array: return PackedInt32Array()

## Only on the host.
var _rules: HungerRules
## Gives the chef, or null if there is none.
var _find_chef: Callable = func() -> Chef: return null
var _is_playing: bool = false


func _ready() -> void:
	set_physics_process(false)


## Only on the host.
func _physics_process(delta: float) -> void:
	_rules.advance(delta)


## Everybody has loaded: the time starts to count.
func begin(find_chef: Callable) -> void:
	finish()
	_find_chef = find_chef
	_is_playing = true
	if multiplayer.is_server():
		_rules = HungerRules.new(GameConfig.balance.hunger_phase_start)
		_rules.phase_reached.connect(_tell_phase)
		set_physics_process(true)


func finish() -> void:
	_is_playing = false
	_rules = null
	set_physics_process(false)


@rpc("authority", "reliable")
func notify_hunger_phase(phase: int) -> void:
	if not _is_playing:
		return
	if phase < 0 or phase >= HungerRules.PHASES.size():
		print("[match] ignored the hunger %d: there is no such phase" % phase)
		return
	var chef: Chef = _find_chef.call()
	if chef != null:
		chef.hunger_phase = phase
	EventBus.hunger_phase_changed.emit(HungerRules.PHASES[phase])


## The host changes first the speed that it allows: the chef runs faster only when it hears it,
## so it is never corrected for that.
func _tell_phase(phase: int) -> void:
	print("[match] hunger: %s" % HungerRules.PHASES[phase])
	notify_hunger_phase(phase)
	var players: PackedInt32Array = get_players.call()
	for player_id: int in players:
		if player_id != multiplayer.get_unique_id():
			notify_hunger_phase.rpc_id(player_id, phase)
