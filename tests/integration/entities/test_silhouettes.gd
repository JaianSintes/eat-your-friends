class_name TestSilhouettes
extends GdUnitTestSuite
## What the chef sees when it gets the positions (GDD §8.2).

const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")
const PLACES: PackedVector3Array = [Vector3(3.0, 0.0, 1.0), Vector3(-2.0, 1.0, 5.0)]

var _chef: Chef
var _silhouettes: Silhouettes


func before_test() -> void:
	_chef = auto_free(CHEF.instantiate())
	add_child(_chef)
	_chef.set_physics_process(false)
	_silhouettes = _chef.get_node("Silhouettes")


func test_they_stay_in_the_level_for_a_while() -> void:
	EventBus.ingredients_revealed.emit(PLACES)
	_chef.position = Vector3(9.0, 0.0, 9.0)
	assert_array(_feet()).is_equal([PLACES[0], PLACES[1]])
	_silhouettes._process(GameConfig.balance.reveal_silhouette_duration - 0.1)
	assert_array(_feet()).has_size(2)
	_silhouettes._process(0.2)
	assert_array(_feet()).is_empty()


func test_the_new_ones_replace_the_old_ones() -> void:
	EventBus.ingredients_revealed.emit(PLACES)
	_silhouettes._process(GameConfig.balance.reveal_silhouette_duration - 0.1)
	EventBus.ingredients_revealed.emit(PackedVector3Array([Vector3.ONE]))
	_silhouettes._process(0.2)
	assert_array(_feet()).is_equal([Vector3.ONE])


func test_they_are_seen_through_the_walls() -> void:
	EventBus.ingredients_revealed.emit(PLACES)
	var body: MeshInstance3D = _silhouettes.get_child(0)
	var material: StandardMaterial3D = body.mesh.surface_get_material(0)
	assert_bool(material.no_depth_test).is_true()


func _feet() -> Array[Vector3]:
	var feet: Array[Vector3] = []
	for body: MeshInstance3D in _silhouettes.get_children():
		var height: float = (body.mesh as CapsuleMesh).height
		feet.append(body.global_position - Vector3.UP * height * 0.5)
	return feet
