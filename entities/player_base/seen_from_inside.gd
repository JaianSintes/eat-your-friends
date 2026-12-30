class_name SeenFromInside
extends RefCounted
## The mesh of a character without its head, for who looks from inside it: the ingredients have no
## neck, so their whole body goes with it, and only their arms and legs are left (GDD §10.2).

const HEAD: StringName = &"head"
const BODY: StringName = &"body"
## They hang from the body of the ingredients, but they are not part of their head.
const ARM: String = "_arm_"
const HAND: String = "hand_"

## Of each mesh that has already been asked for: it takes some milliseconds.
static var _made: Dictionary[Mesh, ArrayMesh] = {}


## The bone that takes the eyes with it.
static func find_head(skeleton: Skeleton3D) -> int:
	return maxi(skeleton.find_bone(HEAD), skeleton.find_bone(BODY))


## Where the eyes are in that skeleton, as high as the camera of the rules when it stands, and how
## its head is turned. In its own axes.
static func find_eyes(skeleton: Skeleton3D, data: CharacterData) -> Transform3D:
	var bone: int = find_head(skeleton)
	var eyes: Vector3 = Vector3.UP * data.camera_height / data.model_scale
	eyes -= skeleton.get_bone_global_rest(bone).origin
	var pose: Transform3D = skeleton.get_bone_global_pose(bone)
	return Transform3D(pose.basis, pose * eyes)


static func create(instance: MeshInstance3D, skeleton: Skeleton3D) -> ArrayMesh:
	if _made.has(instance.mesh):
		return _made[instance.mesh]
	var is_hidden: Array[bool] = []
	for bind: int in instance.skin.get_bind_count():
		var bone: int = instance.skin.get_bind_bone(bind)
		if bone < 0:
			bone = skeleton.find_bone(instance.skin.get_bind_name(bind))
		is_hidden.append(_is_of_head(skeleton, bone))
	var made: ArrayMesh = ArrayMesh.new()
	for surface: int in instance.mesh.get_surface_count():
		var arrays: Array = instance.mesh.surface_get_arrays(surface)
		arrays[Mesh.ARRAY_INDEX] = _keep_the_rest(arrays, is_hidden)
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_made[instance.mesh] = made
	return made


static func _is_of_head(skeleton: Skeleton3D, bone: int) -> bool:
	var bone_name: String = skeleton.get_bone_name(bone)
	if bone_name.contains(ARM) or bone_name.begins_with(HAND):
		return false
	var head: int = find_head(skeleton)
	while bone >= 0 and bone != head:
		bone = skeleton.get_bone_parent(bone)
	return bone == head


## Each vertex goes with its first bone, the heaviest one.
static func _keep_the_rest(arrays: Array, is_hidden: Array[bool]) -> PackedInt32Array:
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var binds: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var kept: PackedInt32Array = []
	for corner: int in range(0, indices.size(), 3):
		if not is_hidden[binds[indices[corner] * 4]]:
			kept.append_array(indices.slice(corner, corner + 3))
	return kept
