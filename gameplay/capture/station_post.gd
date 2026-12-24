class_name StationPost
extends Marker3D
## Post of the cooking station (GDD §6.3): where one of the ingredients marinates. The marker is
## on the floor, in front of its counter.

const GROUP: StringName = &"station_post"

## Identifier of the ingredient that it is for.
@export var ingredient: StringName
## Where the feet of the ingredient go, from the marker: on top of the counter.
@export var seat: Vector3


## In the order of the level, which is the same in every machine.
static func find_all(tree: SceneTree) -> Array[StationPost]:
	var posts: Array[StationPost] = []
	posts.assign(tree.get_nodes_in_group(GROUP))
	return posts


func seat_place() -> Vector3:
	return to_global(seat)
