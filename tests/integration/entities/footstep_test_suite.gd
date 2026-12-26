class_name FootstepTestSuite
extends GdUnitTestSuite
## Players that walk on a floor, for the tests of their steps.

const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")
const INGREDIENT: PackedScene = preload("res://entities/player_base/player_base.tscn")
const AHEAD: Vector2 = Vector2(0.0, 1.0)
## Metres per second, of who walks.
const DATA_SPEED: float = 4.0

var _link: MovementLink


func before_test() -> void:
	_link = auto_free(MovementLink.new())
	add_child(_link)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(90.0, 1.0, 90.0)
	var ground: StaticBody3D = auto_free(StaticBody3D.new())
	ground.collision_layer = CollisionLayers.WORLD
	ground.position.y = -0.5
	ground.add_child(shape)
	add_child(ground)


func _add(scene: PackedScene, place: Vector3, is_local: bool = true) -> PlayerBase:
	var body: PlayerBase = auto_free(scene.instantiate())
	add_child(body)
	body.teleport(place)
	var source: FixedInput = null
	if is_local:
		source = FixedInput.new()
		body.add_child(source)
	body.start(1 if scene == CHEF else 2, _link, source)
	return body


func _keys(body: PlayerBase) -> PlayerIntent:
	return (body.input as FixedInput).keys


func _steps(body: PlayerBase) -> Footsteps:
	return body.get_node("Footsteps")


func _wait(frames: int) -> void:
	for _frame: int in frames:
		await get_tree().physics_frame
	await get_tree().process_frame
