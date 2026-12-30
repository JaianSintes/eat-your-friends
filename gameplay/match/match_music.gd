class_name MatchMusic
extends Node
## What the music of the match says to each player (GDD §11.1): the ingredients hear how near the
## chef is, and the chef does not, because it would give away the camouflaged mushroom.

## Gives the PlayerBase whose ears the local player has, or null.
var _find_ears: Callable = func() -> PlayerBase: return null
## Gives the chef, or null.
var _find_chef: Callable = func() -> Chef: return null


func _ready() -> void:
	set_process(false)
	EventBus.hunger_phase_changed.connect(_on_hunger_phase_changed)


func _exit_tree() -> void:
	AudioManager.stop_music()


func _process(_delta: float) -> void:
	var ears: PlayerBase = _find_ears.call()
	var chef: Chef = _find_chef.call()
	AudioManager.tension = tension_for(ears, chef)


func begin(find_ears: Callable, find_chef: Callable) -> void:
	_find_ears = find_ears
	_find_chef = find_chef
	AudioManager.start_music()
	set_process(true)


## The match is over: the music goes on, but nobody is in danger.
func calm_down() -> void:
	set_process(false)
	AudioManager.tension = 0.0
	AudioManager.hunger = 0.0


static func tension_for(ears: PlayerBase, chef: Chef) -> float:
	if ears == null or ears is Chef or not Chef.is_seen_as(chef):
		return 0.0
	return tension_at(ears.global_position.distance_to(chef.global_position), chef.is_crouched)


## From 0 to 1. A chef that is crouched is not betrayed until it is much closer.
static func tension_at(distance: float, is_chef_crouched: bool) -> float:
	var balance: BalanceConfig = GameConfig.balance
	var start: float = balance.music_tension_start
	var full: float = balance.music_tension_full
	if is_chef_crouched:
		start = balance.music_tension_start_chef_crouched
		full = balance.music_tension_full_chef_crouched
	return clampf(inverse_lerp(start, full, distance), 0.0, 1.0)


func _on_hunger_phase_changed(phase: StringName) -> void:
	AudioManager.hunger = 1.0 if phase == HungerRules.PHASES[-1] else 0.0
