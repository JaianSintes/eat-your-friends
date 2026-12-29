class_name ItemLook
extends Node3D
## What is seen of an object: its model, or a simple shape of its size and colour until it has one.

## An object in the own hand is drawn in front of the walls, as the arm that holds it seems to be.
const IN_FRONT: float = 0.1

var _is_in_front: bool = false


func start(data: ItemData) -> void:
	if data.model != null:
		add_child(data.model.instantiate())
		return
	var shape: MeshInstance3D = MeshInstance3D.new()
	shape.mesh = _shape_of(data)
	shape.position.y = data.size.y * 0.5
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = data.colour
	material.roughness = 0.9
	material.metallic_specular = 0.2
	shape.mesh.surface_set_material(0, material)
	add_child(shape)


## In the hand of who looks.
func set_in_front(value: bool) -> void:
	if value == _is_in_front:
		return
	_is_in_front = value
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = null
		var usual: BaseMaterial3D = mesh.get_active_material(0) as BaseMaterial3D
		if value and usual != null:
			var in_front: BaseMaterial3D = usual.duplicate()
			in_front.use_z_clip_scale = true
			in_front.z_clip_scale = IN_FRONT
			mesh.material_override = in_front


static func _shape_of(data: ItemData) -> PrimitiveMesh:
	match data.form:
		ItemData.Form.BALL:
			var ball: SphereMesh = SphereMesh.new()
			ball.radius = data.size.x * 0.5
			ball.height = data.size.y
			return ball
		ItemData.Form.BOTTLE:
			return _create_round(data, 0.35)
		ItemData.Form.DISC:
			return _create_round(data, 0.5)
	var box: BoxMesh = BoxMesh.new()
	box.size = data.size
	return box


## `top` is the part of its width that it still has above.
static func _create_round(data: ItemData, top: float) -> CylinderMesh:
	var round_one: CylinderMesh = CylinderMesh.new()
	round_one.top_radius = data.size.x * top
	round_one.bottom_radius = data.size.x * 0.5
	round_one.height = data.size.y
	return round_one
