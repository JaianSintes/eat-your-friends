class_name TestTaskObjectsLook
extends GdUnitTestSuite
## The objects of the tasks have their models (GDD §10.3).

const KITCHEN: Material = preload("res://assets/art/restaurant_bits/mat_kitchen.tres")
const OBJECTS: Array[PackedScene] = [
	preload("res://gameplay/tasks/fuse/fuse.tscn"),
	preload("res://gameplay/tasks/fuse/fuse_panel.tscn"),
	preload("res://gameplay/tasks/grate/grate.tscn"),
	preload("res://gameplay/tasks/freight_lift/freight_lift.tscn"),
	preload("res://gameplay/tasks/freight_lift/lift_lever.tscn"),
	preload("res://gameplay/tasks/twin_switches/twin_switch.tscn"),
]
## The lamps that say how a task is going are spheres that change their material.
const LAMP: String = "Light"


func test_everything_but_the_lamps_is_a_model_with_the_colours_of_the_kitchen() -> void:
	for scene: PackedScene in OBJECTS:
		var object: Node = auto_free(scene.instantiate())
		add_child(object)
		var models: int = 0
		for mesh: MeshInstance3D in object.find_children("*", "MeshInstance3D", true, false):
			if mesh.name == LAMP:
				continue
			models += 1
			(
				assert_object(mesh.mesh.surface_get_material(0))
				. override_failure_message("%s: %s" % [scene.resource_path, mesh.name])
				. is_same(KITCHEN)
			)
		assert_int(models).override_failure_message(scene.resource_path).is_greater(0)
