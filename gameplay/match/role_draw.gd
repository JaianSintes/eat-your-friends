class_name RoleDraw
extends RefCounted
## Who is the chef and which ingredient is each one of the others, with what they have chosen in
## the lobby (GDD §2.2). Only the host does it.

## Who plays alone, in a debug build, is an ingredient: a chef without anybody has no match.
const FEWEST_WITH_CHEF: int = 2


## The character of each player. Without a chef there can be more players than ingredients, and
## then some are repeated: it is only for development.
static func draw(
	player_ids: PackedInt32Array,
	choices: LobbyChoices,
	has_chef: bool,
	random: RandomNumberGenerator = RandomNumberGenerator.new()
) -> Dictionary[int, StringName]:
	var chef: int = 0
	if has_chef and player_ids.size() >= FEWEST_WITH_CHEF:
		chef = _draw_chef(player_ids, choices, random)
	var free: Array[StringName] = GameConfig.CHARACTERS.duplicate()
	free.erase(GameConfig.CHEF)
	for player_id: int in player_ids:
		# The one of the chef is free for the others.
		if player_id != chef:
			free.erase(choices.ingredient_of(player_id))
	_shuffle(free, random)
	var characters: Dictionary[int, StringName] = {}
	for player_id: int in player_ids:
		var chosen: StringName = choices.ingredient_of(player_id)
		if player_id == chef:
			chosen = GameConfig.CHEF
		elif chosen == LobbyChoices.NOTHING:
			chosen = GameConfig.INGREDIENT if free.is_empty() else free.pop_back()
		characters[player_id] = chosen
	return characters


## One of the ones that want it, or anybody if nobody does.
static func _draw_chef(
	player_ids: PackedInt32Array, choices: LobbyChoices, random: RandomNumberGenerator
) -> int:
	var candidates: Array = Array(player_ids).filter(choices.wants_chef)
	if candidates.is_empty():
		candidates = Array(player_ids)
	return candidates[random.randi_range(0, candidates.size() - 1)]


## The one of the array does not accept a generator.
static func _shuffle(values: Array[StringName], random: RandomNumberGenerator) -> void:
	for index: int in range(values.size() - 1, 0, -1):
		var other: int = random.randi_range(0, index)
		var value: StringName = values[index]
		values[index] = values[other]
		values[other] = value
