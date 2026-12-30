class_name MissionRules
extends RefCounted
## Which mission each ingredient has, and how many it has delivered (GDD §7.9). Only the host has
## them.

const BRING_SKEWER: StringName = &"bring_skewer"
const HIT_CHEF: StringName = &"hit_chef_plate"
const STAIN_CHEF: StringName = &"stain_chef"
const TRASH_DISH: StringName = &"trash_dish"
const EGG_FRIEND: StringName = &"egg_friend"
const START_FIRE: StringName = &"start_fire"
const CUT_POWER: StringName = &"cut_power"
const DISABLE_TRAP: StringName = &"disable_trap"

var _missions: Dictionary[StringName, MissionData]
## The most that each one delivers, and the ones of the team that give the map.
var _each: int
var _for_map: int
var _random: RandomNumberGenerator = RandomNumberGenerator.new()
var _in_play: Array[int]
var _active: Dictionary[int, Mission] = {}
## Also of who is out of the match: the team keeps them.
var _delivered: Dictionary[int, int] = {}
## The ones that who has escaped did not deliver.
var _left_by_escaped: int = 0
## The identifiers of the ones that each one has had.
var _past: Dictionary[int, Array] = {}


func _init(
	missions: Dictionary[StringName, MissionData],
	players: Array[int],
	balance: BalanceConfig,
	random_seed: int
) -> void:
	_missions = missions
	_in_play = players.duplicate()
	_each = balance.missions_per_ingredient
	_for_map = balance.missions_for_map
	_random.seed = random_seed
	for player_id: int in players:
		_delivered[player_id] = 0
		_past[player_id] = []


## Null if it has none.
func active_of(player_id: int) -> Mission:
	return _active.get(player_id)


func players_with_one() -> Array[int]:
	return _active.keys()


func delivered_by(player_id: int) -> int:
	return _delivered.get(player_id, 0)


func team_count() -> int:
	var count: int = 0
	for player_id: int in _delivered:
		count += _delivered[player_id]
	return count


## Three each. But if because of the eliminations the map is out of reach with that, who is left can
## go on. Who escapes does not change it.
func can_have_more(player_id: int) -> bool:
	if not _in_play.has(player_id):
		return false
	if _delivered[player_id] < _each:
		return true
	var reachable: int = team_count() + _left_by_escaped
	for other_id: int in _in_play:
		reachable += maxi(_each - _delivered[other_id], 0)
	return reachable < _for_map


## A new one instead of the one that it had, or null if there is none. `is_possible` says it of an
## identifier, and `exists`, of an object.
func give(player_id: int, is_possible: Callable, exists: Callable) -> Mission:
	_active.erase(player_id)
	var free: Array[StringName] = _missions.keys().filter(is_possible)
	for mission: Mission in _active.values():
		free.erase(mission.id)
	if free.is_empty():
		return null
	var fresh: Array[StringName] = free.filter(
		func(one: StringName) -> bool: return not _past[player_id].has(one)
	)
	if not fresh.is_empty():
		free = fresh
	var id: StringName = free[_random.randi_range(0, free.size() - 1)]
	var objects: Array[StringName] = _missions[id].objects.filter(exists)
	var asked: Array[StringName] = []
	while asked.size() < _missions[id].asked_count and not objects.is_empty():
		asked.append(objects.pop_at(_random.randi_range(0, objects.size() - 1)))
	_past[player_id].append(id)
	_active[player_id] = Mission.new(id, asked)
	return _active[player_id]


## True if it had that mission, and it was still to be done.
func achieve(player_id: int, id: StringName) -> bool:
	var mission: Mission = active_of(player_id)
	if mission == null or mission.id != id or mission.is_done:
		return false
	mission.is_done = true
	return true


func deliver(player_id: int) -> void:
	_active.erase(player_id)
	_delivered[player_id] += 1


## It has got out of the kitchen.
func escape(player_id: int) -> void:
	_left_by_escaped += maxi(_each - _delivered[player_id], 0)
	forget(player_id)


## It is out of the match.
func forget(player_id: int) -> void:
	_active.erase(player_id)
	_in_play.erase(player_id)
