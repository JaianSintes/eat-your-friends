class_name TestFuseInHand
extends TaskTestSuite
## Where who carries the fuse sees it (GDD §7.1).

const KITCHEN: Material = preload("res://assets/art/restaurant_bits/mat_kitchen.tres")
const PLACES: Dictionary[StringName, Array] = {
	TaskDraw.FUSE_ITEM: [Vector3(0.0, 0.0, -1.0)], TaskDraw.FUSE_PANEL: [Vector3(1.0, 0.0, -1.0)]
}


## It turns with the view of who rolls, instead of crossing it.
func test_it_stays_in_the_same_place_of_the_view() -> void:
	var sessions: Array[Node] = await _create_match(2, PLACES)
	var object: Interactable = _object(sessions[1], &"fuse")
	var fuse: Fuse = object.get_parent()
	_press(sessions[1], object)
	assert_bool(await _until(func() -> bool: return fuse.carrier_id != Fuse.NOBODY)).is_true()
	var body: PlayerBase = _bodies[_id(sessions[1])]
	var camera: Camera3D = body.head().get_node("Camera")
	var size: float = body.data.model_scale
	for is_own: bool in [false, true]:
		body.view.set_active(is_own)
		# The others see it in the arms of the body, and who carries it, in its view.
		var place: Vector3 = (Fuse.IN_HAND if is_own else Fuse.IN_HAND_OF_OTHERS) * size
		for angle: float in [0.0, 2.0]:
			camera.rotation.x = angle
			fuse._process(0.0)
			var seen: Vector3 = camera.global_transform.affine_inverse() * fuse.global_position
			assert_vector(seen).is_equal_approx(place, Vector3.ONE * 0.01)
	body.view.set_active(false)


## Its arm goes with it, and the hand is on it for everybody.
func test_the_hand_is_where_the_fuse_is() -> void:
	var sessions: Array[Node] = await _create_match(2, PLACES)
	var body: PlayerBase = _bodies[_id(sessions[1])]
	var fuse: Fuse = _object(sessions[1], &"fuse").get_parent()
	fuse.carrier_id = body.player_id
	var skeleton: Skeleton3D = body.visual.find_children("*", "Skeleton3D", true, false)[0]
	var hands: PackedVector3Array = []
	body.visual.drawn.connect(
		func() -> void:
			var hand: Transform3D = skeleton.get_bone_global_pose(skeleton.find_bone(&"hand_r"))
			hands.append(skeleton.global_transform * hand.origin)
	)
	for _frame: int in 40:
		await get_tree().process_frame
	assert_float(hands[-1].distance_to(fuse.global_position)).is_less(0.03)
	fuse.carrier_id = Fuse.NOBODY
	assert_bool(body.visual.arm.is_holding).is_false()


## A wall would leave the hand closed on nothing.
func test_only_the_own_one_is_in_front_of_the_walls() -> void:
	var sessions: Array[Node] = await _create_match(2, PLACES)
	var id: int = _id(sessions[1])
	var body: PlayerBase = _bodies[id]
	var fuse: Fuse = _object(sessions[1], &"fuse").get_parent()
	var mesh: MeshInstance3D = fuse.find_children("*", "MeshInstance3D", true, false)[0]
	assert_bool((Fuse.IN_OWN_HAND as BaseMaterial3D).use_z_clip_scale).is_true()
	for is_own: bool in [false, true]:
		body.view.set_active(is_own)
		fuse.carrier_id = id
		assert_bool(body.visual.arm.is_holding).is_true()
		assert_bool(mesh.material_override == Fuse.IN_OWN_HAND).is_equal(is_own)
		fuse.carrier_id = Fuse.NOBODY
		assert_object(mesh.material_override).is_null()
	body.view.set_active(false)


## In the hand it looks like the one on the floor.
func test_its_material_is_the_one_of_the_kitchen() -> void:
	const ONLY_IN_HAND: Array[String] = ["use_z_clip_scale", "z_clip_scale"]
	for property: Dictionary in KITCHEN.get_property_list():
		var id: String = property["name"]
		if property["usage"] & PROPERTY_USAGE_STORAGE and not id.begins_with("resource_"):
			if not ONLY_IN_HAND.has(id):
				assert_that(Fuse.IN_OWN_HAND.get(id)).override_failure_message(id).is_equal(
					KITCHEN.get(id)
				)
