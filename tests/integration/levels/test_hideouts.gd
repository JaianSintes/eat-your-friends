class_name TestHideouts
extends GdUnitTestSuite
## The furniture that opens in the kitchen (GDD §7.5), and that the chef reaches everybody.

const KITCHEN: PackedScene = preload("res://levels/kitchen/kitchen.tscn")
const MIN_COUNT: int = 12
## Metres between two places of the floor that are looked at.
const STEP: float = 0.3
const MARGIN: float = 0.02
## Places around a point where the chef could be.
const RINGS: int = 7
const SIDES: int = 24
## Square metres that the floor of the kitchen has more than.
const LEAST_FLOOR: float = 500.0

var _level: Node3D
var _probe: LevelProbe
var _hideouts: Array[Hideout] = []
var _chef: CharacterData = GameConfig.characters[GameConfig.CHEF]
var _start: Vector3


func before() -> void:
	_level = KITCHEN.instantiate()
	add_child(_level)
	await _step()
	_probe = LevelProbe.new(_level)
	_hideouts = Hideout.find_all(_level)
	_start = (get_tree().get_nodes_in_group(&"spawn_chef")[0] as Node3D).global_position


func after() -> void:
	GameConfig.use_ingredient_size(GameConfig.balance.ingredient_size)
	_probe.free_maps()
	_level.free()


func test_each_one_is_on_the_front_of_a_piece_of_furniture() -> void:
	assert_int(_hideouts.size()).is_greater_equal(MIN_COUNT)
	assert_array(InteractionRules.find_wrong_ids(_level)).is_empty()
	for hideout: Hideout in _hideouts:
		for side: float in [-0.5, 0.5]:
			for height: float in [0.0, 1.0]:
				var corner: Vector3 = Vector3(side * hideout.size.x, height * hideout.size.y, 0.0)
				var from: Vector3 = hideout.to_global(corner * 0.98 + Vector3(0.0, 0.01, 0.2))
				var inwards: Vector3 = -hideout.global_basis.z
				var way: float = _probe.free_length(from, inwards, 1.0, CollisionLayers.WORLD_PROPS)
				_check(hideout, absf(way - 0.2) < MARGIN)


## With the three sizes that the author can choose. Open, the chef reaches who is inside.
func test_everybody_fits_and_can_be_grabbed() -> void:
	for percent: int in GameConfig.sizes:
		GameConfig.use_ingredient_size(percent)
		for hideout: Hideout in _hideouts:
			for character: StringName in GameConfig.CHARACTERS.slice(1):
				var data: CharacterData = GameConfig.characters[character]
				_check(hideout, hideout.has_room_for(data))
				var body: CapsuleShape3D = CapsuleShape3D.new()
				body.radius = data.body_radius
				body.height = data.body_height_crouched
				var middle: Vector3 = Vector3.UP * (body.height * 0.5 + MARGIN)
				var place: Vector3 = hideout.exit_place(data)
				_check(hideout, _probe.is_free(body, place + middle, CollisionLayers.WORLD))
				hideout.is_open = true
				var highest: float = hideout.seat_place().y + body.height * 0.5
				hideout.is_open = false
				_check(hideout, highest < GameConfig.balance.grab_max_height)
	GameConfig.use_ingredient_size(GameConfig.balance.ingredient_size)


## Both of them can stand where they reach it with the key. For the high ones, an ingredient has
## to climb.
func test_everybody_can_point_at_them() -> void:
	var data: CharacterData = GameConfig.characters[GameConfig.INGREDIENT]
	for hideout: Hideout in _hideouts:
		_check(hideout, _can_point_at(hideout, _chef, 0.0))
		var is_high: bool = hideout.global_position.y > data.jump_height
		_check(hideout, is_high or _can_point_at(hideout, data, 0.0))
		if is_high:
			_check(hideout, _can_point_at(hideout, data, 0.95) or _can_point_at(hideout, data, 1.0))


func test_all_open_they_do_not_lock_the_chef() -> void:
	for hideout: Hideout in _hideouts:
		hideout.show_state(true, Hideout.NOBODY)
	await _step()
	var map: RID = _probe.create_map(_chef.body_radius, _chef.body_height, CollisionLayers.WORLD)
	for hideout: Hideout in _hideouts:
		for leaf: Node in hideout.find_children("*", "HideoutLeaf", false, false):
			_check(hideout, (leaf as HideoutLeaf).is_solid())
	for group: StringName in [
		&"spawn_ingredient", &"station_post", &"task_fuse_panel", &"task_switch", &"task_lift_lever"
	]:
		for marker: Node3D in get_tree().get_nodes_in_group(group):
			var way: float = _probe.distance(map, _start, marker.global_position)
			assert_float(way).override_failure_message(marker.name).is_less(INF)
	for hideout: Hideout in _hideouts:
		hideout.show_state(false, Hideout.NOBODY)
	await _step()


## Nobody can stay where the chef never gets, neither walking nor with its hands.
func test_the_chef_reaches_every_place_of_the_floor() -> void:
	# The smallest one fits wherever the others do.
	var smallest: int = GameConfig.sizes.keys().min()
	GameConfig.use_ingredient_size(smallest)
	var data: CharacterData = GameConfig.characters[GameConfig.INGREDIENT]
	var body: CapsuleShape3D = CapsuleShape3D.new()
	body.radius = data.body_radius
	body.height = data.body_height_crouched
	var map: RID = _probe.create_map(_chef.body_radius, _chef.body_height, CollisionLayers.WORLD)
	var its_map: RID = _probe.create_map(body.radius, body.height, CollisionLayers.WORLD)
	var seen: int = 0
	var lost: Array[Vector3] = []
	for zone: LevelZone in get_tree().get_nodes_in_group(LevelZone.GROUP):
		for box: AABB in zone.boxes():
			for column: int in floori(box.size.x / STEP):
				for row: int in floori(box.size.z / STEP):
					var place: Vector3 = Vector3(column + 0.5, 0.0, row + 0.5) * STEP
					place += Vector3(box.position.x, 0.0, box.position.z)
					var centre: Vector3 = place + Vector3.UP * (body.height * 0.5 + MARGIN)
					if not _probe.is_free(body, centre, CollisionLayers.WORLD):
						continue
					seen += 1
					# Behind the closed exits there is nobody.
					var way: float = _probe.distance(its_map, _start, place, STEP)
					if way < INF and not _is_reached(map, centre):
						lost.append(place)
	GameConfig.use_ingredient_size(GameConfig.balance.ingredient_size)
	assert_float(seen * STEP * STEP).is_greater(LEAST_FLOOR)
	assert_array(lost).is_empty()


func _is_reached(map: RID, centre: Vector3) -> bool:
	for ring: int in RINGS:
		var radius: float = GameConfig.balance.grab_range * ring / RINGS
		for side: int in SIDES if ring > 0 else 1:
			var way: Vector3 = Vector3.BACK.rotated(Vector3.UP, TAU * side / SIDES) * radius
			var feet: Vector3 = Vector3(centre.x, 0.0, centre.z) + way
			var nearest: Vector3 = NavigationServer3D.map_get_closest_point(map, feet)
			if (
				absf(nearest.y) > 0.3
				or Vector2(nearest.x, nearest.z).distance_to(Vector2(feet.x, feet.z)) > 0.1
			):
				continue
			var line: Vector3 = Vector3(feet.x, centre.y, feet.z) - centre
			var free: float = _probe.free_length(
				centre, line.normalized(), line.length(), CollisionLayers.WORLD_WALLS
			)
			if free >= line.length() - MARGIN and _probe.distance(map, _start, nearest) < INF:
				return true
	return false


## From some place in front of it, with its feet at that height.
func _can_point_at(hideout: Hideout, data: CharacterData, floor_height: float) -> bool:
	var body: CapsuleShape3D = CapsuleShape3D.new()
	body.radius = data.body_radius
	body.height = data.body_height
	var target: Vector3 = hideout.to_global(Vector3(0.0, hideout.size.y * 0.4, 0.01))
	for ahead: float in [0.25, 0.35, 0.55, 0.65, 0.8, 1.0, 1.2, 1.4]:
		var feet: Vector3 = hideout.to_global(Vector3(0.0, 0.0, ahead))
		feet.y = floor_height
		var centre: Vector3 = feet + Vector3.UP * (body.height * 0.5 + MARGIN)
		var eye: Vector3 = feet + Vector3.UP * data.camera_height
		if eye.distance_to(target) > GameConfig.balance.interact_ray_length:
			continue
		if not _probe.is_free(body, centre, CollisionLayers.WORLD):
			continue
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			eye, target, CollisionLayers.WORLD | CollisionLayers.INTERACTABLES
		)
		query.collide_with_areas = true
		var hit: Dictionary = _level.get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty() and hit["collider"] == hideout.interactable:
			return true
	return false


func _check(hideout: Hideout, is_right: bool) -> void:
	assert_bool(is_right).override_failure_message(str(hideout.name)).is_true()


func _step() -> void:
	for _step_number: int in 3:
		await get_tree().physics_frame
