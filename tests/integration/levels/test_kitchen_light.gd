class_name TestKitchenLight
extends GdUnitTestSuite
## The storage is the only dark zone of the kitchen (GDD §8.1), and the light is calculated
## beforehand (TECH_SPEC §11.2).

const KITCHEN: PackedScene = preload("res://levels/kitchen/kitchen.tscn")
const DARK: StringName = &"storage"
## Distance between two checked points, and what has to be free around them.
const STEP: float = 1.0
const MARGIN: float = 0.2
## Of the range of a lamp: beyond it almost nothing arrives.
const BRIGHT: float = 0.8
## Only what comes in through its doors.
const LIT_SHARE: float = 0.1

var _level: Node3D
var _space: PhysicsDirectSpaceState3D
var _lamps: Array[Node]


func before() -> void:
	_level = auto_free(KITCHEN.instantiate())
	add_child(_level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_space = _level.get_world_3d().direct_space_state
	_lamps = _level.find_children("Lamp*", "OmniLight3D", true, false)


func test_every_other_zone_is_lit_in_all_its_corners() -> void:
	for zone: LevelZone in _level.find_children("*", "LevelZone", true, false):
		if zone.id != DARK:
			var points: Array[Vector3] = _free_points(zone)
			assert_int(points.size()).is_greater(0)
			var dark: Array = points.filter(func(point: Vector3) -> bool: return not _is_lit(point))
			assert_array(dark).override_failure_message("%s: %s" % [zone.id, dark]).is_empty()


func test_the_storage_is_dark_but_not_black() -> void:
	for zone: LevelZone in _level.find_children("*", "LevelZone", true, false):
		if zone.id == DARK:
			var points: Array[Vector3] = _free_points(zone)
			var lit: Array = points.filter(_is_lit)
			assert_int(points.size()).is_greater(0)
			assert_int(lit.size()).is_less(int(points.size() * LIT_SHARE))
	# What there is without the lamps. With 0.03 a player is made out at about 8 m.
	var glows: Array[Node] = _level.find_children("Glow*", "OmniLight3D", true, false)
	assert_array(glows).is_not_empty()
	for glow: OmniLight3D in glows:
		assert_float(glow.light_energy).is_between(0.01, 0.05)


## If this fails, run `python tools/bake_light.py`.
func test_the_light_is_the_one_of_this_level() -> void:
	var light: LevelLight = _level.get_node("Lightmap")
	assert_str(light.fingerprint()).is_equal(light.baked_from)


func test_what_changes_the_light_changes_its_fingerprint() -> void:
	var light: LevelLight = _level.get_node("Lightmap")
	var lamp: OmniLight3D = _lamps[0]
	var table: LevelBlock = _level.get_node("DiningRoom/Table1")
	var colour: Color = (table.material as StandardMaterial3D).albedo_color
	var original: String = light.fingerprint()
	lamp.shadow_enabled = not lamp.shadow_enabled
	assert_str(light.fingerprint()).is_not_equal(original)
	lamp.shadow_enabled = not lamp.shadow_enabled
	(table.material as StandardMaterial3D).albedo_color = Color.BLACK
	assert_str(light.fingerprint()).is_not_equal(original)
	(table.material as StandardMaterial3D).albedo_color = colour
	light.bounces += 1
	assert_str(light.fingerprint()).is_not_equal(original)
	light.bounces -= 1
	assert_str(light.fingerprint()).is_equal(original)


func test_the_light_does_not_change_in_the_game() -> void:
	for light: Light3D in _level.find_children("*", "Light3D", true, false):
		assert_int(light.light_bake_mode).override_failure_message(light.name).is_equal(
			Light3D.BAKE_STATIC
		)


## All that is seen of the level has light, but for what the mushroom can look like: that has the
## light of the characters, so that it is not given away.
func test_everything_that_is_seen_has_light() -> void:
	var light: LevelLight = _level.get_node("Lightmap")
	var with_light: Dictionary[Node, bool] = {}
	for index: int in light.light_data.get_user_count():
		with_light[light.get_node(light.light_data.get_user_path(index))] = true
	for zone: Node in _level.get_children():
		for block: Node in zone.get_children():
			if block is LevelBlock:
				var is_lookalike: bool = block.is_in_group(&"disguise_lookalike")
				for mesh: MeshInstance3D in _meshes(block):
					if mesh.is_visible_in_tree():
						(
							assert_bool(with_light.has(mesh))
							. override_failure_message(str(mesh.get_path()))
							. is_equal(not is_lookalike)
						)


func _meshes(parent: Node) -> Array[MeshInstance3D]:
	var meshes: Array[MeshInstance3D] = []
	for child: Node in parent.get_children(true):
		if child is MeshInstance3D:
			meshes.append(child)
		meshes.append_array(_meshes(child))
	return meshes


func _free_points(zone: LevelZone) -> Array[Vector3]:
	var ball: SphereShape3D = SphereShape3D.new()
	ball.radius = MARGIN
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.collision_mask = CollisionLayers.WORLD
	var points: Array[Vector3] = []
	for box: AABB in zone.boxes():
		for x: int in int(box.size.x / STEP):
			for z: int in int(box.size.z / STEP):
				var place: Vector3 = Vector3(x + 0.5, 0.0, z + 0.5) * STEP + box.position
				query.transform.origin = Vector3(place.x, 1.0, place.z)
				if _space.intersect_shape(query, 1).is_empty():
					points.append(query.transform.origin)
	return points


## A lamp without shadows goes through the walls.
func _is_lit(point: Vector3) -> bool:
	for lamp: OmniLight3D in _lamps:
		if point.distance_to(lamp.global_position) < lamp.omni_range * BRIGHT:
			var line: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				lamp.global_position, point, CollisionLayers.WORLD
			)
			if not lamp.shadow_enabled or _space.intersect_ray(line).is_empty():
				return true
	return false
