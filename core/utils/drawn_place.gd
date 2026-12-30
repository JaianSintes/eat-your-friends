class_name DrawnPlace
extends RefCounted
## Puts something that the level only has once in one of the places that it has for it.


## In a marker of that group: the same number gives the same one in every machine. Null if the
## level has none.
static func put(scene: String, group: StringName, level: Node, random_seed: int) -> Node3D:
	var places: Array[Node] = level.get_tree().get_nodes_in_group(group).filter(
		level.is_ancestor_of
	)
	if places.is_empty():
		return null
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	# Each group has a draw of its own.
	random.seed = hash([random_seed, group])
	var place: Marker3D = places[random.randi_range(0, places.size() - 1)]
	var packed: PackedScene = load(scene)
	var found: Node3D = packed.instantiate()
	level.add_child(found)
	found.global_transform = place.global_transform
	return found
