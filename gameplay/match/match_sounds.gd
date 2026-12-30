class_name MatchSounds
extends Node3D
## What everybody hears of what happens in the match (GDD §11.2). Each machine makes the sounds
## with the events that it already knows: no sound travels. The tasks make their own.

const SOUNDS: SoundLibrary = preload(SoundLibrary.PATH)
const CAMOUFLAGE: StringName = &"camouflage"
## Metres over the feet: about the mouth.
const MOUTH: float = 0.8
## Metres of what is heard as loud from any place. It still comes from its own.
const ANYWHERE: float = INF

## Of the fire, while it sounds.
var _alarm: AudioStreamPlayer
## Gives the PlayerBase of a player, or null.
var _find_player: Callable = func(_player_id: int) -> PlayerBase: return null
## Gives the chef, or null.
var _find_chef: Callable = func() -> Chef: return null


func _ready() -> void:
	EventBus.ingredient_grabbed.connect(_on_grabbed.unbind(1))
	EventBus.ingredient_placed.connect(_play_from_chef.bind(SoundLibrary.CHEF_LAUGH).unbind(2))
	EventBus.marinating_started.connect(_on_marinating_started.unbind(2))
	EventBus.dish_ready.connect(_play_from.bind(SoundLibrary.DISH_READY))
	EventBus.ingredient_eaten.connect(_play_from_chef.bind(SoundLibrary.EAT).unbind(1))
	EventBus.ingredient_rescued.connect(_on_rescued.unbind(1))
	EventBus.ingredient_knocked_down.connect(_on_knocked_down)
	EventBus.chef_stunned.connect(_play_from_chef.bind(SoundLibrary.STUNNED).unbind(2))
	EventBus.ability_activated.connect(_on_ability_activated)
	EventBus.ability_ended.connect(_on_ability_ended)
	EventBus.item_picked_up.connect(_on_item_picked_up)
	EventBus.item_landed.connect(_on_item_landed)
	EventBus.item_broken.connect(_on_item_broken)
	EventBus.hideout_moved.connect(_on_hideout_moved)
	EventBus.trap_sprung.connect(_on_trap_sprung)
	EventBus.trap_released.connect(_play_from.bind(SoundLibrary.SET_FREE))
	EventBus.fire_stage_changed.connect(_on_fire_stage_changed)
	EventBus.extinguisher_used.connect(_on_extinguisher_used)
	EventBus.power_changed.connect(_on_power_changed)
	EventBus.mission_delivered.connect(_on_mission_delivered.unbind(2))
	EventBus.hunger_phase_changed.connect(_on_hunger_phase_changed)
	EventBus.exit_closed.connect(_play_everywhere.bind(SoundLibrary.EXIT_CLOSED))
	EventBus.match_finished.connect(_on_match_finished)


func begin(find_player: Callable, find_chef: Callable) -> void:
	_find_player = find_player
	_find_chef = find_chef


func _on_grabbed(player_id: int) -> void:
	_play_from(player_id, SoundLibrary.GRABBED)
	_play_from_chef(SoundLibrary.CHEF_GRAB)


func _on_marinating_started(player_id: int) -> void:
	_play_from(player_id, SoundLibrary.MARINATE)


func _on_rescued(player_id: int) -> void:
	_play_from(player_id, SoundLibrary.RESCUED)


func _on_knocked_down(player_id: int) -> void:
	_play_from(player_id, SoundLibrary.SCARE)


## The Camouflage is discreet: who does it is hiding.
func _on_ability_activated(player_id: int, ability: StringName) -> void:
	var id: StringName = StringName(SoundLibrary.ABILITY % ability)
	_play_from(player_id, id, ability == CAMOUFLAGE)


func _on_ability_ended(player_id: int, ability: StringName) -> void:
	if ability == CAMOUFLAGE:
		_play_from(player_id, SoundLibrary.CAMOUFLAGE_END, true)


## The rest of the objects have no sound until the author chooses it.
func _on_item_picked_up(item: StringName, _player_id: int, place: Vector3) -> void:
	if item != TaskBoard.FUSE:
		return
	var metres: float = GameConfig.balance.footstep_radius_walk
	PlacedSound.play_at(self, place, SOUNDS.find(SoundLibrary.FUSE_TAKE), metres)


func _on_item_landed(item: StringName, place: Vector3) -> void:
	var is_loud: bool = GameConfig.items[item].is_loud
	var id: StringName = SoundLibrary.ITEM_LAND_LOUD if is_loud else SoundLibrary.ITEM_LAND_SMALL
	_play_item(item, place, id)


## Crockery, or something soft against somebody.
func _on_item_broken(item: StringName, _player_id: int, place: Vector3) -> void:
	var does_break: bool = GameConfig.items[item].does_break
	var id: StringName = SoundLibrary.PLATE_BREAK if does_break else SoundLibrary.ITEM_LAND_SMALL
	_play_item(item, place, id)


## Discreet, but it can be heard.
func _on_hideout_moved(_is_open: bool, place: Vector3) -> void:
	var metres: float = GameConfig.balance.footstep_radius_walk
	PlacedSound.play_at(self, place, SOUNDS.find(SoundLibrary.DRAWER), metres)


## The chef hears it wherever it is, and from where (B3-D87).
func _on_trap_sprung(_player_id: int, place: Vector3) -> void:
	var chef: Chef = _find_chef.call()
	var is_chef: bool = chef != null and chef.is_local
	var metres: float = ANYWHERE if is_chef else GameConfig.balance.item_noise_radius_loud
	PlacedSound.play_at(self, place, SOUNDS.find(SoundLibrary.TRAP_SNAP), metres)


## Until somebody puts the fire out.
func _on_fire_stage_changed(stage: StringName) -> void:
	if stage == FireRules.ALARM:
		_alarm = AudioManager.play(SOUNDS.find(SoundLibrary.FIRE_ALARM))
	elif is_instance_valid(_alarm):
		_alarm.queue_free()


func _on_extinguisher_used(place: Vector3) -> void:
	var metres: float = GameConfig.balance.item_noise_radius_loud
	PlacedSound.play_at(self, place, SOUNDS.find(SoundLibrary.EXTINGUISHER), metres)


func _on_power_changed(_is_on: bool, _player_id: int, place: Vector3) -> void:
	var metres: float = GameConfig.balance.item_noise_radius_loud
	PlacedSound.play_at(self, place, SOUNDS.find(SoundLibrary.MAIN_PANEL), metres)


func _on_mission_delivered(player_id: int) -> void:
	_play_from(player_id, SoundLibrary.MISSION_DELIVERED, true)


## In the whole map (B3-D36). The first phase is how the match starts.
func _on_hunger_phase_changed(phase: StringName) -> void:
	if phase != HungerRules.PHASES[0]:
		_play_everywhere(StringName(SoundLibrary.CHEF_ROAR % phase))


func _on_match_finished(outcomes: Dictionary[int, StringName]) -> void:
	var outcome: StringName = outcomes.get(multiplayer.get_unique_id(), &"")
	var has_won: bool = outcome in MatchOutcome.VICTORIES
	_play_everywhere(SoundLibrary.VICTORY if has_won else SoundLibrary.DEFEAT)


func _play_everywhere(id: StringName) -> void:
	AudioManager.play(SOUNDS.find(id))


func _play_item(item: StringName, place: Vector3, id: StringName) -> void:
	var balance: BalanceConfig = GameConfig.balance
	var is_loud: bool = GameConfig.items[item].is_loud
	var metres: float = (
		balance.item_noise_radius_loud if is_loud else balance.item_noise_radius_small
	)
	PlacedSound.play_at(self, place, SOUNDS.find(id), metres)


## As far as somebody who sprints, or as who walks if it is discreet.
func _play_from(player_id: int, id: StringName, is_discreet: bool = false) -> void:
	var balance: BalanceConfig = GameConfig.balance
	var metres: float = (
		balance.footstep_radius_walk if is_discreet else balance.footstep_radius_sprint
	)
	var body: PlayerBase = _find_player.call(player_id)
	_play_at(body, id, metres)


func _play_from_chef(id: StringName) -> void:
	var chef: Chef = _find_chef.call()
	_play_at(chef, id, GameConfig.balance.footstep_radius_sprint)


func _play_at(body: PlayerBase, id: StringName, metres: float) -> void:
	if body != null:
		var place: Vector3 = body.global_position + Vector3.UP * MOUTH
		PlacedSound.play_at(self, place, SOUNDS.find(id), metres)
