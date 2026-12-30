class_name ItemPlaces
extends RefCounted
## Where the level can have objects, and in which zone each place is (GDD §7.4).

const GROUP: StringName = &"item_place"

## In the order of the level, which is the same in every machine.
var _places: Array[Vector3] = []
var _zones: Array[StringName] = []


func _init(level: Node) -> void:
	var zones: Array[Node] = _find_in(level, LevelZone.GROUP)
	for marker: Node3D in _find_in(level, GROUP):
		for zone: LevelZone in zones:
			if zone.has_point(marker.global_position):
				_places.append(marker.global_position)
				_zones.append(zone.id)
				break


## The ones of the zones of that object.
func of(data: ItemData) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for index: int in _places.size():
		if _zones[index] in data.zones:
			found.append(_places[index])
	return found


func draw(random_seed: int) -> Array[ItemSpot]:
	var drawn: Dictionary[int, StringName] = ItemDraw.draw(random_seed, _zones, GameConfig.items)
	var spots: Array[ItemSpot] = []
	for index: int in drawn:
		spots.append(ItemSpot.new(drawn[index], Transform3D(Basis.IDENTITY, _places[index])))
	return spots


static func _find_in(level: Node, group: StringName) -> Array[Node]:
	return level.get_tree().get_nodes_in_group(group).filter(level.is_ancestor_of)
