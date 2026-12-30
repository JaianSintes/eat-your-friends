class_name TestHideouts
extends GdUnitTestSuite
## The furniture that opens in the kitchen (GDD §7.5), and that the chef reaches everybody.

const KITCHEN: PackedScene = preload("res://levels/kitchen/kitchen.tscn")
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


func _check(hideout: Hideout, is_right: bool) -> void:
	assert_bool(is_right).override_failure_message(str(hideout.name)).is_true()


func _step() -> void:
	for _step_number: int in 3:
		await get_tree().physics_frame
