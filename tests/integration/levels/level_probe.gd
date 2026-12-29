class_name LevelProbe
extends RefCounted
## Measures a level for the tests: ways, accesses and lines of sight. The navigation mesh only
## exists here: nobody moves on its own in the game.

const CELL: float = 0.1
## Distance between two checks along the border of a zone.
const STEP: float = 0.1
## A bit over the floor, so that touching it is not a collision.
const FLOOR_MARGIN: float = 0.05
## Beyond any line of the level.
const FAR: float = 100.0

var _level: Node3D
var _space: PhysicsDirectSpaceState3D
var _maps: Array[RID] = []
var _regions: Array[RID] = []


func _init(level: Node3D) -> void:
	_level = level
	_space = level.get_world_3d().direct_space_state


## The servers do not count references.
func free_maps() -> void:
	for rid: RID in _regions + _maps:
		NavigationServer3D.free_rid(rid)


## Map with the places where a body of that size fits.
func create_map(radius: float, height: float, mask: int) -> RID:
	var mesh: NavigationMesh = NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = mask
	mesh.cell_size = CELL
	mesh.cell_height = CELL
	# Whole cells: the engine warns when it has to round them itself.
	mesh.agent_radius = ceilf(snappedf(radius / CELL, 0.01)) * CELL
	mesh.agent_height = ceilf(snappedf(height / CELL, 0.01)) * CELL
	mesh.agent_max_climb = CELL
	var source: NavigationMeshSourceGeometryData3D = NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, _level)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	var map: RID = NavigationServer3D.map_create()
	NavigationServer3D.map_set_use_async_iterations(map, false)
	NavigationServer3D.map_set_cell_size(map, CELL)
	NavigationServer3D.map_set_cell_height(map, CELL)
	NavigationServer3D.map_set_active(map, true)
	var region: RID = NavigationServer3D.region_create()
	NavigationServer3D.region_set_use_async_iterations(region, false)
	NavigationServer3D.region_set_map(region, map)
	NavigationServer3D.region_set_navigation_mesh(region, mesh)
	NavigationServer3D.map_force_update(map)
	_maps.append(map)
	_regions.append(region)
	return map


## Length of the shortest way, or infinite if there is none that ends that near.
func distance(map: RID, from: Vector3, to: Vector3, error: float = 1.0) -> float:
	var path: PackedVector3Array = NavigationServer3D.map_get_path(map, from, to, true)
	# Without a way, the engine goes to the nearest point that can be reached.
	if path.is_empty() or path[-1].distance_to(to) > error or path[0].distance_to(from) > 1.0:
		return INF
	var length: float = 0.0
	for index: int in range(1, path.size()):
		length += path[index].distance_to(path[index - 1])
	return length


## Width of each opening of that height between a zone and what is around it.
func accesses(zone: LevelZone, height: float, mask: int) -> PackedFloat64Array:
	var widths: PackedFloat64Array = []
	for box: AABB in zone.boxes():
		var size: Vector2 = Vector2(box.size.x, box.size.z)
		var corner: Vector3 = Vector3(box.position.x, 0.0, box.position.z)
		var across: Vector3 = corner + Vector3(size.x, 0.0, size.y)
		widths.append_array(_openings(zone, corner, Vector3.RIGHT, size.x, height, mask))
		widths.append_array(_openings(zone, corner, Vector3.BACK, size.y, height, mask))
		widths.append_array(_openings(zone, across, Vector3.LEFT, size.x, height, mask))
		widths.append_array(_openings(zone, across, Vector3.FORWARD, size.y, height, mask))
	return widths


## Free length ahead of a point, up to a limit.
func free_length(from: Vector3, direction: Vector3, limit: float, mask: int) -> float:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from, from + direction * limit, mask
	)
	var hit: Dictionary = _space.intersect_ray(query)
	if hit.is_empty():
		return limit
	var place: Vector3 = hit["position"]
	return from.distance_to(place)


func is_free(shape: Shape3D, centre: Vector3, mask: int) -> bool:
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform.origin = centre
	query.collision_mask = mask
	return _space.intersect_shape(query, 1).is_empty()


func _openings(
	zone: LevelZone, from: Vector3, along: Vector3, length: float, height: float, mask: int
) -> PackedFloat64Array:
	var outwards: Vector3 = along.cross(Vector3.UP)
	var shape: BoxShape3D = BoxShape3D.new()
	var depth: Vector3 = outwards.abs() * 0.8
	shape.size = along.abs() * STEP * 0.5 + depth + Vector3.UP * (height - FLOOR_MARGIN * 2.0)
	var widths: PackedFloat64Array = []
	var width: float = 0.0
	for index: int in roundi(length / STEP):
		var place: Vector3 = from + along * (index + 0.5) * STEP + Vector3.UP * height * 0.5
		var is_same_zone: bool = (
			zone.has_point(place + outwards) or zone.has_point(place - outwards)
		)
		var leads_outside: bool = not (
			zone.has_point(place + outwards) and zone.has_point(place - outwards)
		)
		if is_same_zone and leads_outside and is_free(shape, place, mask):
			width += STEP
		elif width > 0.0:
			widths.append(width)
			width = 0.0
	if width > 0.0:
		widths.append(width)
	return widths
