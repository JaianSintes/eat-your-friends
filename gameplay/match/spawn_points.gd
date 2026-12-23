class_name SpawnPoints
extends RefCounted
## Where each character appears: the ingredients together and the chef far away (GDD §3.1).

const INGREDIENTS: StringName = &"spawn_ingredient"
const CHEF: StringName = &"spawn_chef"

var _tree: SceneTree
## Points already given in each group.
var _given: Dictionary[StringName, int] = {}


func _init(tree: SceneTree) -> void:
	_tree = tree


## The same in every machine if they ask in the same order.
func next_for(character: StringName) -> Marker3D:
	var group: StringName = CHEF if character == GameConfig.CHEF else INGREDIENTS
	var places: Array[Node] = _tree.get_nodes_in_group(group)
	var index: int = _given.get(group, 0)
	_given[group] = index + 1
	return places[index % places.size()]
