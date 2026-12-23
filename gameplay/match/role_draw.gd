class_name RoleDraw
extends RefCounted
## Who is the chef and which ingredient is each one of the others (GDD §2.2). Until the lobby
## lets them choose (M5), everything is drawn. Only the host does it.

## Who plays alone, in a debug build, is an ingredient: a chef without anybody has no match.
const FEWEST_WITH_CHEF: int = 2


## The character of each player. Without a chef there can be more players than ingredients, and
## then some are repeated: it is only for development.
static func draw(
	player_ids: PackedInt32Array, has_chef: bool, random: RandomNumberGenerator
) -> Dictionary[int, StringName]:
	var characters: Dictionary[int, StringName] = {}
	var ingredients: Array[StringName] = GameConfig.CHARACTERS.duplicate()
	ingredients.erase(GameConfig.CHEF)
	_shuffle(ingredients, random)
	var chef_index: int = random.randi_range(0, player_ids.size() - 1)
	if not has_chef or player_ids.size() < FEWEST_WITH_CHEF:
		chef_index = -1
	var next: int = 0
	for index: int in player_ids.size():
		if index == chef_index:
			characters[player_ids[index]] = GameConfig.CHEF
		else:
			characters[player_ids[index]] = ingredients[next % ingredients.size()]
			next += 1
	return characters


## The one of the array does not accept a generator.
static func _shuffle(values: Array[StringName], random: RandomNumberGenerator) -> void:
	for index: int in range(values.size() - 1, 0, -1):
		var other: int = random.randi_range(0, index)
		var value: StringName = values[index]
		values[index] = values[other]
		values[other] = value
