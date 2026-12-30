class_name ExtinguisherStation
extends StaticBody3D
## Where the extinguisher starts, and where the chef fills it again (GDD §7.7).

const GROUP: StringName = &"extinguisher_station"
const ITEM: StringName = &"extinguisher"

@onready var interactable: Interactable = $Interactable
@onready var _place: Marker3D = $Place


func _ready() -> void:
	interactable.hold_time = GameConfig.balance.extinguisher_recharge_hold
	set_open(false)


## Null if the level has none.
static func find(tree: SceneTree) -> ExtinguisherStation:
	return tree.get_first_node_in_group(GROUP) as ExtinguisherStation


## The extinguisher of the match, for ItemLink.
static func spots(tree: SceneTree) -> Array[ItemSpot]:
	var station: ExtinguisherStation = find(tree)
	if station == null:
		return []
	return [ItemSpot.new(ITEM, station._place.global_transform)]


## Only while somebody carries it empty: if not, it would be in front of what stands on it.
func set_open(is_open: bool) -> void:
	interactable.collision_layer = CollisionLayers.INTERACTABLES if is_open else 0
