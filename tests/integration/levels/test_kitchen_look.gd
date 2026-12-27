class_name TestKitchenLook
extends GdUnitTestSuite
## What is seen in the level: it has no boxes that nobody expects, and is where the collisions are
## (GDD §8.1).

const KITCHEN: PackedScene = preload("res://levels/kitchen/kitchen.tscn")
const WALLS: ShaderMaterial = preload("res://levels/kitchen/materials/mat_walls.tres")
const FURNITURE: Material = preload("res://assets/art/restaurant_bits/mat_kitchen.tres")
## What does not stop the players does not go more than this out of a wall or a counter.
const FLAT: float = 0.13
const TOLERANCE: float = 0.02
## Of the way out: small balls on the wall, over the door.
const BULBS: StringName = &"Lights"
## Boxes until the author approves the pieces that the pack does not have (#185). The ones that the
## mushroom can look like are boxes too, in `levels/kitchen/objects/`.
const WAITING: Array[String] = [
	"Bench", "Container", "Desk", "ExitDoor", "Lockers", "Shelf", "Table"
]

var _level: Node3D


func before() -> void:
	_level = KITCHEN.instantiate()
	add_child(_level)


func after() -> void:
	_level.free()


func test_there_are_no_other_boxes() -> void:
	for block: LevelBlock in _blocks():
		var is_dressed: bool = not block.models.is_empty() or block.material is ShaderMaterial
		var is_waiting: bool = WAITING.has(str(block.name).rstrip("0123456789"))
		assert_bool(is_dressed).override_failure_message(block.name).is_equal(not is_waiting)


## Players stop where they see the piece. Only the taps go out of it, by the top.
func test_the_models_fill_their_collision() -> void:
	for block: LevelBlock in _blocks():
		if block.models.is_empty():
			continue
		var seen: AABB = AABB()
		for mesh: MeshInstance3D in _meshes(block):
			if mesh.is_visible_in_tree():
				var box: AABB = _box_of(mesh, block)
				seen = box if seen.size == Vector3.ZERO else seen.merge(box)
		var solid: AABB = AABB(Vector3(-block.size.x, 0.0, -block.size.z) * 0.5, block.size)
		assert_vector(seen.position).override_failure_message(block.name).is_equal_approx(
			solid.position, Vector3.ONE * TOLERANCE
		)
		(
			assert_vector(Vector3(seen.size.x, solid.size.y, seen.size.z))
			. override_failure_message(block.name)
			. is_equal_approx(solid.size, Vector3.ONE * TOLERANCE)
		)
		assert_float(seen.size.y).override_failure_message(block.name).is_between(
			solid.size.y - TOLERANCE, solid.size.y + 0.25
		)


## Nothing stops the players there. The head of who jumps from a counter gets almost to the ceiling,
## so there is no height out of reach.
func test_the_decoration_is_not_in_the_way() -> void:
	var seen: int = 0
	for mesh: MeshInstance3D in _meshes(_level):
		if _is_solid(mesh) or mesh.get_parent().name == BULBS:
			continue
		seen += 1
		var box: AABB = _box_of(mesh, _level)
		(
			assert_float(box.size[box.get_shortest_axis_index()])
			. override_failure_message(str(mesh.get_path()))
			. is_less(FLAT)
		)
	assert_int(seen).is_greater(0)


## With only one, everything is drawn together.
func test_all_the_furniture_shares_its_material() -> void:
	for block: LevelBlock in _blocks():
		if block.models.is_empty():
			continue
		for mesh: MeshInstance3D in _meshes(block):
			if mesh.is_visible_in_tree() and not mesh.mesh is BoxMesh:
				assert_int(mesh.mesh.get_surface_count()).is_equal(1)
				assert_object(mesh.get_active_material(0)).is_same(FURNITURE)


## The walls know the zones by their own list.
func test_the_walls_know_where_the_zones_are() -> void:
	var areas: PackedVector4Array = WALLS.get_shader_parameter(&"areas")
	var looks: PackedInt32Array = WALLS.get_shader_parameter(&"looks")
	var look_of: Dictionary[int, StringName] = {}
	var inside: int = 0
	for node: Node in get_tree().get_nodes_in_group(LevelZone.GROUP):
		var zone: LevelZone = node
		for box: AABB in zone.boxes():
			var end: Vector3 = box.end
			var index: int = areas.find(Vector4(box.position.x, box.position.z, end.x, end.z))
			if index < 0:
				# Only one is not in the list: the one with the look of what is outside.
				assert_str(zone.id).is_equal("loading_bay")
				continue
			inside += 1
			assert_str(look_of.get_or_add(looks[index], zone.id)).is_equal(zone.id)
	assert_int(inside).is_equal(areas.size())


## Whether it is a part of something that stops the players.
func _is_solid(mesh: MeshInstance3D) -> bool:
	var parent: Node = mesh.get_parent()
	while parent != _level:
		if parent is StaticBody3D:
			return true
		parent = parent.get_parent()
	return false


func _blocks() -> Array[LevelBlock]:
	var blocks: Array[LevelBlock] = []
	for body: Node in _level.find_children("*", "StaticBody3D", true, false):
		if body is LevelBlock:
			blocks.append(body)
	return blocks


func _meshes(parent: Node) -> Array[MeshInstance3D]:
	var meshes: Array[MeshInstance3D] = []
	for child: Node in parent.get_children(true):
		if child is MeshInstance3D:
			meshes.append(child)
		meshes.append_array(_meshes(child))
	return meshes


func _box_of(mesh: MeshInstance3D, from: Node3D) -> AABB:
	return from.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
