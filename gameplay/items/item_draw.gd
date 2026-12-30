class_name ItemDraw
extends RefCounted
## Which object starts in each place of a match (GDD §7.4). The host draws a number and tells it:
## with the same number and the same level, every machine gets the same.


## `zones` is the zone of each place. Returns the objects by the index of their place.
static func draw(
	random_seed: int, zones: Array[StringName], items: Dictionary[StringName, ItemData]
) -> Dictionary[int, StringName]:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	# Not the numbers of the tasks, that come out of the same seed.
	random.seed = hash([random_seed, "items"])
	var free: Array = range(zones.size())
	var drawn: Dictionary[int, StringName] = {}
	for id: StringName in _in_order(items):
		for _copy: int in items[id].copies:
			var own: Array = free.filter(
				func(index: int) -> bool: return zones[index] in items[id].zones
			)
			if own.is_empty():
				break
			var place: int = own[random.randi_range(0, own.size() - 1)]
			free.erase(place)
			drawn[place] = id
	return drawn


## First the ones that can be in fewer zones, before the others fill them.
static func _in_order(items: Dictionary[StringName, ItemData]) -> Array[StringName]:
	var ids: Array[StringName] = items.keys()
	ids.sort_custom(
		func(one: StringName, other: StringName) -> bool:
			var difference: int = items[one].zones.size() - items[other].zones.size()
			return String(one) < String(other) if difference == 0 else difference < 0
	)
	return ids
