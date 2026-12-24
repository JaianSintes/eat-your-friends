class_name Lamp
extends RefCounted
## Small lights of the objects of the level: they shine, but light up nothing.


static func light_up(mesh: MeshInstance3D, color: Color) -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	mesh.material_override = material
