class_name PerfCharacter
extends Node3D
## Stand-in for a real character, with its budget: 20,000 triangles, a skeleton and a
## 2048 x 2048 texture. The real ones arrive in M4.

const TOON: Shader = preload("res://assets/shaders/character_toon.gdshader")
const OUTLINE: Shader = preload("res://assets/shaders/character_outline.gdshader")
const TEXTURE_SIZE: int = 2048
const STEP_SPEED: float = 9.0
const STEP_ANGLE: float = 0.7
const EYE_COLOR: Color = Color(0.03, 0.03, 0.03)
const BODY: int = 0
const LIMBS: Array[Vector3] = [
	Vector3(-0.36, 0.62, 0.0),
	Vector3(0.36, 0.62, 0.0),
	Vector3(-0.15, 0.3, 0.0),
	Vector3(0.15, 0.3, 0.0)
]

@export var tint: Color = Color.WHITE
@export var has_outline: bool = true

var triangle_count: int = 0

var _skeleton: Skeleton3D
var _time: float = 0.0


func _ready() -> void:
	_skeleton = Skeleton3D.new()
	add_child(_skeleton)
	_add_bone("body", Vector3.ZERO)
	for index: int in LIMBS.size():
		_add_bone("limb_%d" % index, LIMBS[index])
	var mesh: ArrayMesh = _build_mesh()
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _build_material()
	_skeleton.add_child(instance)
	instance.skin = _skeleton.create_skin_from_rest_transforms()
	instance.skeleton = NodePath("..")
	triangle_count = roundi(mesh.surface_get_array_index_len(0) / 3.0)


func _process(delta: float) -> void:
	_time += delta
	var swing: float = sin(_time * STEP_SPEED) * STEP_ANGLE
	for index: int in LIMBS.size():
		# Opposite arm and leg move together.
		var direction: float = 1.0 if index in [0, 3] else -1.0
		_skeleton.set_bone_pose_rotation(index + 1, Quaternion(Vector3.RIGHT, swing * direction))
	var bounce: Vector3 = Vector3.UP * absf(cos(_time * STEP_SPEED)) * 0.05
	_skeleton.set_bone_pose_position(BODY, bounce)


func _add_bone(bone_name: String, origin: Vector3) -> void:
	var bone: int = _skeleton.add_bone(bone_name)
	if bone != BODY:
		_skeleton.set_bone_parent(bone, BODY)
	_skeleton.set_bone_rest(bone, Transform3D(Basis.IDENTITY, origin))
	_skeleton.reset_bone_pose(bone)


func _build_mesh() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var egg: Transform3D = Transform3D(
		Basis.from_scale(Vector3(0.62, 0.78, 0.58)), Vector3.UP * 0.62
	)
	_append(tool, _sphere(96, 63), egg, BODY, Color.WHITE)
	for side: float in [-0.12, 0.12]:
		var eye: Transform3D = Transform3D(
			Basis.from_scale(Vector3(0.09, 0.15, 0.06)), Vector3(side, 0.74, 0.27)
		)
		_append(tool, _sphere(24, 15), eye, BODY, EYE_COLOR)
	var limb: CapsuleMesh = CapsuleMesh.new()
	limb.radius = 0.06
	limb.height = 0.32
	limb.radial_segments = 32
	limb.rings = 7
	for index: int in LIMBS.size():
		var origin: Vector3 = LIMBS[index] + Vector3.DOWN * 0.13
		_append(tool, limb, Transform3D(Basis.IDENTITY, origin), index + 1, Color.WHITE)
	tool.index()
	return tool.commit()


func _sphere(segments: int, rings: int) -> SphereMesh:
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radial_segments = segments
	sphere.rings = rings
	return sphere


func _append(
	tool: SurfaceTool, part: PrimitiveMesh, placement: Transform3D, bone: int, color: Color
) -> void:
	var arrays: Array = part.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var normal_basis: Basis = placement.basis.inverse().transposed()
	for index: int in indices:
		tool.set_color(color)
		tool.set_uv(uvs[index])
		tool.set_normal((normal_basis * normals[index]).normalized())
		tool.set_bones(PackedInt32Array([bone, 0, 0, 0]))
		tool.set_weights(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))
		tool.add_vertex(placement * vertices[index])


func _build_material() -> ShaderMaterial:
	var image: Image = Image.create_empty(TEXTURE_SIZE, TEXTURE_SIZE, true, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	var toon: ShaderMaterial = ShaderMaterial.new()
	toon.shader = TOON
	toon.set_shader_parameter("tint", tint)
	toon.set_shader_parameter("albedo_texture", ImageTexture.create_from_image(image))
	if has_outline:
		var outline: ShaderMaterial = ShaderMaterial.new()
		outline.shader = OUTLINE
		toon.next_pass = outline
	return toon
