class_name Highlight
extends RefCounted
## White outline around everything that an object is made of, also behind the walls.
##
## The first pass marks where the object is, without painting anything. The second one is the
## object a bit bigger, only out of that mark: so the outline goes around the whole object, and
## not around each one of its pieces.

const MASK: Shader = preload("res://assets/shaders/highlight_mask.gdshader")
const OUTLINE: Shader = preload("res://assets/shaders/highlight_outline.gdshader")
## Every mark has to be there before the first outline.
const MASK_PRIORITY: int = 100
## A flat mesh has no thickness to divide by.
const THINNEST: Vector3 = Vector3.ONE * 0.001

var _meshes: Array[MeshInstance3D] = []


func show_on(target: Node3D) -> void:
	clear()
	if target == null:
		return
	for mesh: MeshInstance3D in target.find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = _create_material(mesh.get_aabb())
		_meshes.append(mesh)


func clear() -> void:
	for mesh: MeshInstance3D in _meshes:
		if is_instance_valid(mesh):
			mesh.material_overlay = null
	_meshes.clear()


func _create_material(box: AABB) -> ShaderMaterial:
	var outline: ShaderMaterial = ShaderMaterial.new()
	outline.shader = OUTLINE
	outline.render_priority = MASK_PRIORITY + 1
	outline.set_shader_parameter(&"middle", box.get_center())
	outline.set_shader_parameter(&"half_size", (box.size * 0.5).max(THINNEST))
	var mask: ShaderMaterial = ShaderMaterial.new()
	mask.shader = MASK
	mask.render_priority = MASK_PRIORITY
	mask.next_pass = outline
	return mask
