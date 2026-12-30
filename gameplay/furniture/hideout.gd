class_name Hideout
extends Node3D
## A piece of furniture that opens, and where an ingredient can hide (GDD §7.5). It goes in front
## of the LevelBlock that it opens: its origin is in the middle of the base of the hole, and its
## front is +Z.

## It gets stuck, or it does not any more.
signal jammed

const GROUP: StringName = &"hideout"
const NOBODY: int = 0
## Metres that the volume to use it comes out of the front.
const REACH: float = 0.03
## The dark hole that is seen when it is open.
const HOLE: float = 0.02
const HOLE_COLOUR: Color = Color(0.05, 0.035, 0.03)
## Metres that who is inside comes out when somebody opens a door, so that it is seen.
const PEEK: float = 0.12
## Metres between the front and the eyes of who is inside a closed one.
const EYES: float = 0.2
## Metres between the front and the body of who comes out.
const EXIT_MARGIN: float = 0.1
## Of the dough that keeps it closed.
const DOUGH: float = 0.09
const DOUGH_COLOUR: Color = Color(0.93, 0.76, 0.45)

## The block that it opens.
@export var furniture: LevelBlock
## Of the hole: width, height and depth.
@export var size: Vector3 = Vector3(0.7, 0.7, 0.7)
## 0 if it is a drawer.
@export_range(0, 2) var doors: int = 1
## Metres that the drawer comes out.
@export var drawer_depth: float = 0.5
@export var colour: Color = Color.WHITE

var is_open: bool = false
## Who hides in it, as the host says.
var occupant: int = NOBODY
## Seconds that only the chef can open it (GDD §6.6).
var jam_left: float = 0.0

var _leaves: Array[HideoutLeaf] = []
var _hole: MeshInstance3D = MeshInstance3D.new()
var _inside: HideoutInside
var _dough: MeshInstance3D = MeshInstance3D.new()

@onready var interactable: Interactable = $Interactable
@onready var _front: CollisionShape3D = $Interactable/Front


func _ready() -> void:
	# The names of the furniture are only different in each zone.
	interactable.id = "hideout_%s_%s" % [owner.name if owner != null else &"", name]
	var volume: BoxShape3D = BoxShape3D.new()
	volume.size = Vector3(size.x, size.y, REACH * 2.0)
	_front.shape = volume
	_front.position.y = size.y * 0.5
	_add_hole()
	_add_dough()
	set_physics_process(false)
	if doors == 0:
		var drawer: HideoutLeaf = _add_leaf(Vector3.ZERO)
		drawer.be_drawer(Vector3(size.x, size.y, drawer_depth), colour)
	for index: int in doors:
		# The hinges are at the sides.
		var side: float = 1.0 if index == 0 else -1.0
		var door: HideoutLeaf = _add_leaf(Vector3.LEFT * side * size.x * 0.5)
		door.be_door(Vector2(size.x / doors, size.y), side, colour)
	for leaf: HideoutLeaf in _leaves:
		leaf.touch.transform = leaf.transform * leaf.touch.transform
		interactable.add_child(leaf.touch)


func _physics_process(delta: float) -> void:
	jam_left -= delta
	if jam_left <= 0.0:
		jam(0.0)


## In the order of the level, which is the same in every machine.
static func find_all(level: Node) -> Array[Hideout]:
	var found: Array[Hideout] = []
	for node: Node in level.get_tree().get_nodes_in_group(GROUP):
		if level.is_ancestor_of(node):
			found.append(node as Hideout)
	return found


## Crouched.
func has_room_for(data: CharacterData) -> bool:
	var width: float = data.body_radius * 2.0
	return data.body_height_crouched <= size.y and width <= minf(size.x, size.z)


## The open doors do not stop that ingredient, or they do again: it was the chef.
func let_through(body: PlayerBase, value: bool = true) -> void:
	for leaf: HideoutLeaf in _leaves:
		if value:
			body.add_collision_exception_with(leaf)
		else:
			body.remove_collision_exception_with(leaf)


func show_state(is_it_open: bool, its_occupant: int) -> void:
	is_open = is_it_open
	occupant = its_occupant
	_hole.visible = is_open
	for leaf: HideoutLeaf in _leaves:
		leaf.set_open(is_open)


## For that many seconds, or not any more.
func jam(seconds: float) -> void:
	var was_jammed: bool = _dough.visible
	jam_left = seconds
	_dough.visible = seconds > 0.0
	set_physics_process(_dough.visible)
	if was_jammed != _dough.visible:
		jammed.emit()


## For who sees from inside it, only while it is closed. The model of the furniture has faces
## that look inwards, and they would cover the slit.
func show_inside(is_seen: bool, eyes: float = 0.0) -> void:
	if is_seen == (_inside != null):
		return
	if furniture != null:
		furniture.visible = not is_seen
	for leaf: HideoutLeaf in _leaves:
		leaf.visible = not is_seen
	if is_seen:
		_inside = HideoutInside.new(size, eyes)
		add_child(_inside)
	else:
		_inside.queue_free()
		_inside = null


## Where the feet of who hides go: when it is open, it is seen.
func seat_place() -> Vector3:
	if not is_open:
		return to_global(Vector3.FORWARD * EYES)
	return to_global(Vector3.BACK * (drawer_depth * 0.5 if doors == 0 else PEEK))


## Where the feet of who comes out go.
func exit_place(data: CharacterData) -> Vector3:
	return to_global(Vector3.BACK * (data.body_radius + EXIT_MARGIN))


## To look out of it.
func front_yaw() -> float:
	return global_rotation.y + PI


func _add_leaf(hinge: Vector3) -> HideoutLeaf:
	var leaf: HideoutLeaf = HideoutLeaf.new()
	leaf.position = hinge
	add_child(leaf)
	_leaves.append(leaf)
	return leaf


## Across the front, for everybody to see that it is stuck.
func _add_dough() -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(size.x * 0.9, DOUGH, DOUGH)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = DOUGH_COLOUR
	mesh.material = material
	_dough.mesh = mesh
	_dough.position = Vector3(0.0, size.y * 0.5, REACH)
	_dough.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_dough.hide()
	add_child(_dough)


func _add_hole() -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(size.x, size.y, HOLE)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = HOLE_COLOUR
	mesh.material = material
	_hole.mesh = mesh
	_hole.position.y = size.y * 0.5
	_hole.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_hole.hide()
	add_child(_hole)
