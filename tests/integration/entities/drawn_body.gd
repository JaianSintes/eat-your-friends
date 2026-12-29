class_name DrawnBody
extends RefCounted
## Where the vertices of a character are drawn, with its bones where they are now: the box of a
## mesh only knows where they are at rest.


## In the level. Only the ones whose first bone is in `bones`, or all of them if it is empty.
static func vertices_of(look: CharacterLook, bones: PackedStringArray = []) -> PackedVector3Array:
	var found: PackedVector3Array = []
	var skeleton: Skeleton3D = look.find_children("*", "Skeleton3D", true, false)[0]
	for mesh: MeshInstance3D in look.meshes():
		var poses: Array[Transform3D] = []
		var is_wanted: Array[bool] = []
		for bind: int in mesh.skin.get_bind_count():
			var bone: int = mesh.skin.get_bind_bone(bind)
			if bone < 0:
				bone = skeleton.find_bone(mesh.skin.get_bind_name(bind))
			poses.append(
				(
					skeleton.global_transform
					* skeleton.get_bone_global_pose(bone)
					* mesh.skin.get_bind_pose(bind)
				)
			)
			is_wanted.append(bones.is_empty() or bones.has(skeleton.get_bone_name(bone)))
		for surface: int in mesh.mesh.get_surface_count():
			found.append_array(_draw(mesh.mesh.surface_get_arrays(surface), poses, is_wanted))
	return found


## Lowest and highest, in metres of the level.
static func range_of(look: CharacterLook) -> Vector2:
	var lowest: float = INF
	var highest: float = -INF
	for vertex: Vector3 in vertices_of(look):
		lowest = minf(lowest, vertex.y)
		highest = maxf(highest, vertex.y)
	return Vector2(lowest, highest)


static func _draw(
	arrays: Array, poses: Array[Transform3D], is_wanted: Array[bool]
) -> PackedVector3Array:
	var rest: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var binds: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var found: PackedVector3Array = []
	# A mesh can keep vertices that no triangle uses.
	var used: Dictionary[int, bool] = {}
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for index: int in indices:
		used[index] = true
	for index: int in used:
		# Each one has four, from the heaviest one.
		if not is_wanted[binds[index * 4]]:
			continue
		var place: Vector3 = Vector3.ZERO
		for slot: int in range(index * 4, index * 4 + 4):
			if weights[slot] > 0.0:
				place += poses[binds[slot]] * rest[index] * weights[slot]
		found.append(place)
	return found
