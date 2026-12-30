class_name HideoutLeaf
extends StaticBody3D
## The door or the drawer of a piece of furniture that opens. Open, it stops the chef, and the
## ingredients go through it (GDD §7.5). It has its place when it is open: closed, the model of the
## furniture shows it, and here there is only its handle.
##
## The look is provisional, until the furniture has its own models (B4-D45).

const THICKNESS: float = 0.05
const HANDLE: Vector3 = Vector3(0.14, 0.04, 0.04)
## What is used with the hands is red (B4-D42).
const HANDLE_COLOUR: Color = Color(0.86, 0.13, 0.1)
## Metres that the volume to use it comes out of it.
const REACH: float = 0.03
## Seconds to open. It is only seen: the way changes at once.
const TIME: float = 0.15

var is_open: bool = false
## To point at it while it is open, in the axes of the leaf. It goes in the Interactable of its
## furniture.
var touch: CollisionShape3D = CollisionShape3D.new()

var _box: BoxShape3D = BoxShape3D.new()
var _collision: CollisionShape3D = CollisionShape3D.new()
var _gate: Gate = Gate.new()
var _look: Node3D = Node3D.new()
var _handle: MeshInstance3D
var _closed: Transform3D
var _opened: Transform3D
var _progress: float = 0.0


func _init() -> void:
	collision_layer = 0
	collision_mask = 0
	_collision.shape = _box
	_gate.is_free_for = func(player: PlayerBase) -> bool: return not Chef.is_seen_as(player)
	for child: Node in [_collision, _gate, _look] as Array[Node]:
		add_child(child)
	touch.disabled = true


## A door of that size with its hinge in its origin. `side` is 1 if it goes to the right of the
## hinge when it is closed, and -1 if it goes to its left.
func be_door(size: Vector2, side: float, colour: Color) -> void:
	_box.size = Vector3(THICKNESS, size.y, size.x)
	_collision.position = Vector3(0.0, size.y * 0.5, size.x * 0.5)
	_closed = Transform3D.IDENTITY
	_opened = Transform3D(Basis(Vector3.UP, -side * PI * 0.5), Vector3.ZERO)
	_add_board(
		Vector3(size.x, size.y, THICKNESS), Vector3(side * size.x, size.y, 0.0) * 0.5, colour
	)
	_add_handle(Vector3(side * (size.x - HANDLE.x), _find_grip(size.y), 0.0))
	_finish()


## A drawer of that size that comes out all its depth.
func be_drawer(size: Vector3, colour: Color) -> void:
	_box.size = size
	_collision.position = Vector3(0.0, size.y, size.z) * 0.5
	_closed = Transform3D(Basis.IDENTITY, Vector3.FORWARD * size.z)
	_opened = Transform3D.IDENTITY
	var side: Vector3 = Vector3(THICKNESS, size.y, size.z)
	var front: float = size.z - THICKNESS * 0.5
	_add_board(Vector3(size.x, size.y, THICKNESS), Vector3(0.0, size.y * 0.5, front), colour)
	_add_board(Vector3(size.x, THICKNESS, size.z), Vector3(0.0, 0.0, size.z * 0.5), colour)
	for way: float in [-0.5, 0.5]:
		var place: Vector3 = Vector3(way * (size.x - THICKNESS), size.y * 0.5, size.z * 0.5)
		_add_board(side, place, colour)
	_add_handle(Vector3(0.0, _find_grip(size.y), size.z))
	_finish()


## The way of the chef is closed when the furniture is open.
func is_solid() -> bool:
	return collision_layer != 0


## The host does not check who goes through with its own copy: the machines do not see it change
## at the same time (TECH_SPEC §5.6).
func set_open(value: bool) -> void:
	is_open = value
	touch.disabled = not value
	set_process(true)
	set_physics_process(true)


## It does not become solid on top of the chef. Each machine looks at the chef that it shows: in
## its own one, the chef can have come in before knowing that this is open. So the host, that saw
## it outside, lets it be there until it comes out.
func _physics_process(_delta: float) -> void:
	if not is_open:
		collision_layer = 0
		set_physics_process(false)
		return
	var chef: PlayerBase = _find_chef_in_the_way()
	if not is_solid():
		if chef != null:
			return
		collision_layer = CollisionLayers.WORLD_PROPS
		_gate.close()
	elif chef != null and chef.probe.is_inside(self):
		_gate.close()


func _process(delta: float) -> void:
	var end: float = 1.0 if is_open else 0.0
	_progress = move_toward(_progress, end, delta / TIME)
	set_process(_progress != end)
	_look.transform = _closed.interpolate_with(_opened, _progress)
	for board: Node3D in _look.get_children():
		board.visible = _progress > 0.0 or board == _handle


func _finish() -> void:
	var volume: BoxShape3D = BoxShape3D.new()
	volume.size = _box.size + Vector3.ONE * REACH * 2.0
	touch.shape = volume
	touch.transform = _collision.transform
	_process(0.0)


func _find_chef_in_the_way() -> PlayerBase:
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = _box
	query.transform = _collision.global_transform
	query.collision_mask = CollisionLayers.CHEF
	var hits: Array[Dictionary] = get_world_3d().direct_space_state.intersect_shape(query, 1)
	return null if hits.is_empty() else hits[0]["collider"]


## High in what is low, and in the middle of what is as tall as a person.
func _find_grip(height: float) -> float:
	return minf(height * 0.8, 1.0)


func _add_board(size: Vector3, place: Vector3, colour: Color) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = colour
	mesh.material = material
	var board: MeshInstance3D = MeshInstance3D.new()
	board.mesh = mesh
	board.position = place
	board.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_look.add_child(board)
	return board


func _add_handle(place: Vector3) -> void:
	var out: Vector3 = Vector3.BACK * (THICKNESS + HANDLE.z) * 0.5
	_handle = _add_board(HANDLE, place + out, HANDLE_COLOUR)
