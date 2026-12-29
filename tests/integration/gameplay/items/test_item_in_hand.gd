class_name TestItemInHand
extends GdUnitTestSuite
## An object in the hand of who carries it (GDD §7.4), for its player and for the others.

const INGREDIENT: PackedScene = preload("res://entities/player_base/player_base.tscn")
const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")
const PLATE: StringName = &"plate"

var _body: PlayerBase
var _item: Item


## It turns with the view of who rolls, instead of crossing it.
func test_it_stays_in_the_same_place_of_the_view() -> void:
	for scene: PackedScene in [INGREDIENT, CHEF]:
		_create(scene)
		_item.be_carried(_body, true)
		var camera: Camera3D = _body.head().get_node("Camera")
		for is_own: bool in [false, true]:
			_body.view.set_active(is_own)
			var place: Vector3 = Item.IN_HAND if is_own else Item.IN_HAND_OF_OTHERS
			if _body is Chef:
				place = Item.IN_HAND_AS_THE_CHEF if is_own else Item.IN_HAND_OF_THE_CHEF
			for angle: float in [0.0, 2.0]:
				camera.rotation.x = angle
				_item._process(0.0)
				var seen: Vector3 = camera.global_transform.affine_inverse() * _item.global_position
				assert_vector(seen).is_equal_approx(
					place * _body.data.model_scale, Vector3.ONE * 0.01
				)
		_remove()


## Its arm goes with it, and the hand is on it for everybody.
func test_the_hand_is_where_the_object_is() -> void:
	for scene: PackedScene in [INGREDIENT, CHEF]:
		_create(scene)
		_item.be_carried(_body, true)
		var skeleton: Skeleton3D = _body.visual.find_children("*", "Skeleton3D", true, false)[0]
		var hands: PackedVector3Array = []
		_body.visual.drawn.connect(
			func() -> void:
				var hand: Transform3D = skeleton.get_bone_global_pose(skeleton.find_bone(&"hand_r"))
				hands.append(skeleton.global_transform * hand.origin)
		)
		for _frame: int in 40:
			await get_tree().process_frame
		assert_float(hands[-1].distance_to(_item.global_position)).is_less(0.03)
		_item.rest_at(Vector3.ZERO)
		assert_bool(_body.visual.arm.is_holding).is_false()
		_remove()


## A wall would leave the hand closed on nothing.
func test_only_the_own_one_is_in_front_of_the_walls() -> void:
	_create(INGREDIENT)
	var mesh: MeshInstance3D = _item.find_children("*", "MeshInstance3D", true, false)[0]
	for is_own: bool in [false, true]:
		_body.view.set_active(is_own)
		_item.be_carried(_body, true)
		assert_bool(_body.visual.arm.is_holding).is_true()
		var material: BaseMaterial3D = mesh.material_override
		assert_bool(material != null and material.use_z_clip_scale).is_equal(is_own)
		_item.rest_at(Vector3.ZERO)
		assert_object(mesh.material_override).is_null()
	_remove()


func test_only_the_one_in_the_hand_is_seen() -> void:
	_create(INGREDIENT)
	_item.be_carried(_body, false)
	assert_bool(_item.visible).is_false()
	assert_bool(_body.visual.arm.is_holding).is_false()
	_item.be_carried(_body, true)
	assert_bool(_item.visible).is_true()
	_item.be_carried(_body, false)
	assert_bool(_item.visible).is_false()
	assert_bool(_body.visual.arm.is_holding).is_false()
	_remove()


## It would hang in the air next to the object that everybody sees.
func test_in_disguise_nobody_sees_it() -> void:
	_create(INGREDIENT)
	_item.be_carried(_body, true)
	for is_disguised: bool in [true, false]:
		_body.is_disguised = is_disguised
		_item._process(0.0)
		assert_bool(_item.visible).is_equal(not is_disguised)
		assert_bool(_body.visual.arm.is_holding).is_equal(not is_disguised)
	_remove()


## Its arms are for its prey.
## It would come out through the door.
func test_inside_closed_furniture_nobody_sees_it() -> void:
	_create(INGREDIENT)
	_item.be_carried(_body, true)
	for is_closed: bool in [true, false]:
		_body.captivity.be_hidden(Vector3.ZERO, 0.0, is_closed)
		_item._process(0.0)
		assert_bool(_item.visible).is_equal(not is_closed)
	_remove()


func test_the_chef_with_somebody_in_its_arms_does_not_show_it() -> void:
	_create(CHEF)
	_item.be_carried(_body, true)
	for is_loaded: bool in [true, false]:
		_body.visual.moves.is_loaded = is_loaded
		_item._process(0.0)
		assert_bool(_item.visible).is_equal(not is_loaded)
	_remove()


## It has left the session while it carried it.
func test_without_its_player_it_is_not_seen_and_does_not_fail() -> void:
	_create(INGREDIENT)
	_item.be_carried(_body, true)
	_body.free()
	_item._process(0.0)
	assert_bool(_item.visible).is_false()
	_item.rest_at(Vector3.ONE)
	assert_bool(_item.visible).is_true()
	_item.free()


func test_each_object_of_the_catalogue_can_be_seen() -> void:
	for id: StringName in GameConfig.items:
		_item = _create_item(id)
		var meshes: Array[Node] = _item.find_children("*", "MeshInstance3D", true, false)
		assert_array(meshes).override_failure_message(id).is_not_empty()
		var box: AABB = (meshes[0] as MeshInstance3D).mesh.get_aabb()
		assert_float(box.get_longest_axis_size()).override_failure_message(id).is_between(0.05, 0.6)
		_item.free()


func test_it_falls_little_by_little() -> void:
	_item = _create_item(PLATE)
	_item.global_position = Vector3(0.0, 1.0, 0.0)
	_item.rest_at(Vector3(2.0, 0.0, 0.0))
	assert_vector(_item.global_position).is_equal(Vector3(2.0, 1.0, 0.0))
	_item._process(0.1)
	assert_float(_item.global_position.y).is_between(0.5, 0.99)
	for _frame: int in 20:
		_item._process(0.1)
	assert_float(_item.global_position.y).is_equal(0.0)
	_item.free()


func _create(scene: PackedScene) -> void:
	_body = scene.instantiate()
	add_child(_body)
	_body.set_physics_process(false)
	_item = _create_item(PLATE)


func _create_item(id: StringName) -> Item:
	var item: Item = Item.create(1, ItemSpot.new(id, Transform3D.IDENTITY))
	add_child(item)
	return item


func _remove() -> void:
	_body.view.set_active(false)
	_item.free()
	_body.free()
