class_name StationPost
extends Marker3D
## Post of the cooking station (GDD §6.3): where one of the ingredients marinates, and where the
## others rescue it. The marker is on the floor, in front of its counter: the rescued one
## appears there.

const GROUP: StringName = &"station_post"

## Identifier of the ingredient that it is for.
@export var ingredient: StringName

## Its origin is where the feet of the ingredient go: on top of the counter. Its volume also
## has the counter inside, so pointing at either of them is enough.
@onready var rescue: Interactable = $Rescue
@onready var dome: ServingDome = $Rescue/Dome


func _ready() -> void:
	rescue.id = "rescue_%s" % ingredient
	rescue.hold_time = GameConfig.balance.rescue_hold_time


## In the order of the level, which is the same in every machine.
static func find_all(tree: SceneTree) -> Array[StationPost]:
	var posts: Array[StationPost] = []
	posts.assign(tree.get_nodes_in_group(GROUP))
	return posts


## The one that the chef has in front, or null. If it reaches two, the one that it looks at.
## `margin` are the metres that the host adds for the delay.
static func find_in_front_of(
	chef: PlayerBase, from: Vector3, yaw: float, margin: float = 0.0
) -> StationPost:
	var posts: Array[StationPost] = find_all(chef.get_tree())
	var seats: Array[Vector3] = []
	for post: StationPost in posts:
		seats.append(post.seat_place())
	var index: int = GrabRules.find_most_centred(chef.get_world_3d(), from, yaw, seats, margin)
	return null if index < 0 else posts[index]


func seat_place() -> Vector3:
	return rescue.global_position
