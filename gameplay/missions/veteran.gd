class_name Veteran
extends StaticBody3D
## The old ingredient that gives missions, in front of its cupboard (GDD §7.9). It is decorative: it
## looks forward, and gets into the cupboard when MissionLink says that it has seen the chef.

const PLACES: StringName = &"veteran_place"
const SCENE: String = "res://gameplay/missions/veteran.tscn"
const MATERIAL: ShaderMaterial = preload("res://gameplay/missions/veteran_material.tres")
## Its animations. In the ones of the cupboard, it walks and the door turns with its hand.
const IDLE: StringName = &"idle"
const NOD: StringName = &"nod"
const HAPPY: StringName = &"happy"
const SHUT: StringName = &"shut"
const OPEN: StringName = &"open"
## Seconds from one animation to another.
const BLEND: float = 0.12
## The bones that say where it is and how open the door is.
const ROOT_BONE: String = "root"
const DOOR_BONE: String = "door"

var is_hidden: bool = false

## Where its body is, or goes to: it ends one way before it starts the other.
var _is_inside: bool = false
var _skeleton: Skeleton3D
var _animations: AnimationPlayer
var _root_bone: int
var _door_bone: int

@onready var interactable: Interactable = $Interactable
@onready var _body: Node3D = $Body
@onready var _door: Node3D = $Door
@onready var _eyes: Marker3D = $Eyes
@onready var _shadow: RoundShadow = $RoundShadow


func _ready() -> void:
	_body.scale = Vector3.ONE * GameConfig.ingredient_size.percent / IngredientSize.WHOLE
	_shadow.fit(GameConfig.ingredient_size.body_radius)
	_skeleton = _body.find_children("*", "Skeleton3D", true, false)[0]
	_root_bone = _skeleton.find_bone(ROOT_BONE)
	_door_bone = _skeleton.find_bone(DOOR_BONE)
	for mesh: MeshInstance3D in _body.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = MATERIAL
		mesh.layers = RoundShadow.CHARACTERS
	_animations = _body.find_children("*", "AnimationPlayer", true, false)[0]
	_animations.animation_finished.connect(_go_on.unbind(1))
	_animations.play(IDLE)
	_skeleton.skeleton_updated.connect(_follow)


## Whether that place is in front of its eyes, near and without a wall in between.
func sees(place: Vector3) -> bool:
	var balance: BalanceConfig = GameConfig.balance
	var angle: float = GrabRules.angle_to(global_position, global_rotation.y, place)
	if not is_near(place) or angle > deg_to_rad(balance.veteran_view_angle) * 0.5:
		return false
	var line: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		_eyes.global_position, place, CollisionLayers.WORLD_WALLS
	)
	return get_world_3d().direct_space_state.intersect_ray(line).is_empty()


## Without counting the height.
func is_near(place: Vector3) -> bool:
	var way: Vector3 = place - global_position
	way.y = 0.0
	return way.length() <= GameConfig.balance.veteran_hide_distance


## Into its cupboard, or out of it.
func hide_away(value: bool) -> void:
	is_hidden = value
	if _animations.current_animation not in [SHUT, OPEN]:
		_go_on()


## Somebody has spoken to it.
func nod() -> void:
	_do_once(NOD)


## Somebody has done what it asked for.
func celebrate() -> void:
	_do_once(HAPPY)


func _do_once(animation_name: StringName) -> void:
	if not is_hidden and not _is_inside and _animations.current_animation != OPEN:
		_animations.play(animation_name, BLEND)


## What it has to do now that the last thing has ended.
func _go_on() -> void:
	if is_hidden != _is_inside:
		_is_inside = is_hidden
		_animations.play(SHUT if _is_inside else OPEN, BLEND)
	elif not _is_inside:
		_animations.play(IDLE, BLEND)


## The door turns as much as its bone, and the shadow goes below the feet.
func _follow() -> void:
	var rest: Quaternion = _skeleton.get_bone_rest(_door_bone).basis.get_rotation_quaternion()
	var turned: Quaternion = rest.inverse() * _skeleton.get_bone_pose_rotation(_door_bone)
	_door.rotation.y = Basis(turned).get_euler().y
	var feet: Vector3 = _skeleton.to_global(_skeleton.get_bone_global_pose(_root_bone).origin)
	feet = to_local(feet)
	_shadow.position.x = feet.x
	_shadow.position.z = feet.z
