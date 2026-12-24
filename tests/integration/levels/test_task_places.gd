class_name TestTaskPlaces
extends GdUnitTestSuite
## Every possible place of a task, in the real kitchen: against its wall, and within reach of an
## ingredient that stands in front of it.

const KITCHEN: PackedScene = preload("res://levels/kitchen/kitchen.tscn")
const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")
const ID: int = 7
## Metres from the marker to its wall, and to who uses the object.
const TO_WALL: float = 0.75
const TO_PLAYER: float = 0.5

var _level: Node3D
var _player: PlayerBase


func before_test() -> void:
	_level = auto_free(KITCHEN.instantiate())
	add_child(_level)
	_player = PLAYER.instantiate()
	_player.data = GameConfig.characters[&"potato"]
	_level.add_child(_player)
	_player.set_physics_process(false)
	_player.interactor.player_id = ID


func test_every_place_can_be_used() -> void:
	for group: StringName in TaskLink.SCENES:
		for place: Marker3D in get_tree().get_nodes_in_group(group):
			await _check_place(TaskLink.SCENES[group], place)


func _check_place(scene: PackedScene, place: Marker3D) -> void:
	var object: Node3D = scene.instantiate()
	_level.add_child(object)
	object.global_transform = place.global_transform
	var interactable: Interactable = object.get_node("Interactable")
	_player.global_position = place.global_position + place.global_basis.z * TO_PLAYER
	await get_tree().physics_frame
	await get_tree().physics_frame
	var probe: LevelProbe = LevelProbe.new(_level)
	var knee: Vector3 = place.global_position + Vector3.UP * 0.5
	var wall: float = probe.free_length(
		knee, -place.global_basis.z, 5.0, CollisionLayers.WORLD_WALLS
	)
	assert_float(wall).override_failure_message("%s: no wall" % place.name).is_less(TO_WALL)
	_check_it_is_seen(object, wall, place)
	var body: CapsuleShape3D = CapsuleShape3D.new()
	body.radius = _player.data.body_radius
	body.height = _player.data.body_height - 0.1
	var middle: float = _player.data.body_height * 0.5 + 0.05
	var centre: Vector3 = _player.global_position + Vector3.UP * middle
	(
		assert_bool(probe.is_free(body, centre, CollisionLayers.WORLD))
		. override_failure_message("%s: nobody fits in front" % place.name)
		. is_true()
	)
	var eye: Vector3 = _player.global_position + Vector3.UP * _player.data.camera_height
	var direction: Vector3 = eye.direction_to(interactable.global_position)
	_player.interactor.update(0.0, false, eye, direction)
	(
		assert_object(_player.interactor.target)
		. override_failure_message("%s cannot be used" % place.name)
		. is_same(interactable)
	)
	object.free()


## Each piece comes out of the wall, and none goes deep into it.
func _check_it_is_seen(object: Node3D, wall: float, place: Marker3D) -> void:
	for node: Node in object.find_children("*", "MeshInstance3D"):
		var piece: MeshInstance3D = node
		var to_object: Transform3D = object.global_transform.inverse() * piece.global_transform
		var box: AABB = to_object * piece.get_aabb()
		(
			assert_bool(box.end.z > -wall + 0.02 and box.position.z > -wall - 0.05)
			. override_failure_message("%s: %s is inside the wall" % [place.name, piece.name])
			. is_true()
		)
