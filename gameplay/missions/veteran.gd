class_name Veteran
extends StaticBody3D
## The old ingredient that gives missions, in front of its cupboard (GDD §7.9). It is decorative: it
## looks forward, and gets into the cupboard when MissionLink says that it has seen the chef.

const PLACES: StringName = &"veteran_place"
const SCENE: String = "res://gameplay/missions/veteran.tscn"
## Seconds to get in or out, and to nod.
const MOVE: float = 0.35
const NOD: float = 0.12
## Radians of the open door, and of a nod.
const DOOR_OPEN: float = 2.2
const NOD_ANGLE: float = -0.25

var is_hidden: bool = false

var _tween: Tween

@onready var interactable: Interactable = $Interactable
@onready var _body: Node3D = $Body
@onready var _door: Node3D = $Door
@onready var _eyes: Marker3D = $Eyes
@onready var _outside: Vector3 = _body.position
@onready var _inside: Vector3 = ($Inside as Marker3D).position


func _ready() -> void:
	_door.rotation.y = DOOR_OPEN


## In one of the places of the level: the same number gives the same one in every machine. Null if
## the level has none.
static func put_in(level: Node, random_seed: int) -> Veteran:
	var places: Array[Node] = level.get_tree().get_nodes_in_group(PLACES).filter(
		level.is_ancestor_of
	)
	if places.is_empty():
		return null
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	# Not the same draw as the one of the tasks.
	random.seed = hash([random_seed, PLACES])
	var place: Marker3D = places[random.randi_range(0, places.size() - 1)]
	var scene: PackedScene = load(SCENE)
	var veteran: Veteran = scene.instantiate()
	level.add_child(veteran)
	veteran.global_transform = place.global_transform
	return veteran


## Whether that place is in front of its eyes, near and without a wall in between.
func sees(place: Vector3) -> bool:
	var balance: BalanceConfig = GameConfig.balance
	var angle: float = GrabRules.angle_to(global_position, global_rotation.y, place)
	if not is_near(place) or angle > deg_to_rad(balance.veteran_sight_half_angle):
		return false
	var line: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		_eyes.global_position, place, CollisionLayers.WORLD_WALLS
	)
	return get_world_3d().direct_space_state.intersect_ray(line).is_empty()


## Without counting the height.
func is_near(place: Vector3) -> bool:
	var way: Vector3 = place - global_position
	way.y = 0.0
	return way.length() <= GameConfig.balance.veteran_sight_distance


## Into its cupboard, or out of it.
func hide_away(value: bool) -> void:
	is_hidden = value
	_start_tween()
	_body.rotation.x = 0.0
	if is_hidden:
		_tween.tween_property(_body, ^"position", _inside, MOVE)
		_tween.tween_property(_door, ^"rotation:y", 0.0, MOVE)
	else:
		_tween.tween_property(_door, ^"rotation:y", DOOR_OPEN, MOVE)
		_tween.tween_property(_body, ^"position", _outside, MOVE)


## Somebody has spoken to it.
func nod() -> void:
	if is_hidden:
		return
	_start_tween()
	for angle: float in [NOD_ANGLE, 0.0, NOD_ANGLE, 0.0]:
		_tween.tween_property(_body, ^"rotation:x", angle, NOD)


func _start_tween() -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
