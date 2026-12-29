class_name TestInteractionRules
extends GdUnitTestSuite
## Where the host measures the distance to an object from.

const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")
const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")
const POINT: Vector3 = Vector3(0.0, 0.85, -1.25)
const NEAR: Vector3 = Vector3(0.0, 0.0, 0.4)
const FAR: Vector3 = Vector3(0.0, 0.0, 2.5)


## After a cut in the connection, the host shows the player further back for a while.
func test_only_the_last_known_place_counts() -> void:
	var body: PlayerBase = auto_free(PLAYER.instantiate())
	add_child(body)
	body.sync.set("_body", body)
	var object: Interactable = auto_free(Interactable.new())
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = BoxShape3D.new()
	object.add_child(collision)
	object.position = POINT + Vector3.FORWARD * 0.5
	add_child(object)
	await get_tree().physics_frame
	body.global_position = FAR
	body.sync.buffer.add(MovementState.create(0.0, NEAR, Vector2.ZERO, false), 0.0)
	assert_str(InteractionRules.find_reach_problem(body, object, POINT)).is_empty()
	body.sync.buffer.clear()
	body.global_position = NEAR
	body.sync.buffer.add(MovementState.create(0.0, FAR, Vector2.ZERO, false), 0.0)
	assert_str(InteractionRules.find_reach_problem(body, object, POINT)).is_equal(
		InteractionRules.TOO_FAR
	)


## The reason goes to the log.
func test_each_one_that_cannot_use_objects_has_its_reason() -> void:
	var body: PlayerBase = auto_free(PLAYER.instantiate())
	add_child(body)
	body.can_move = true
	body.is_disguised = true
	assert_str(InteractionRules.find_rejection(body, null, POINT)).is_equal(
		InteractionRules.DISGUISED
	)
	var chef: Chef = auto_free(CHEF.instantiate())
	add_child(chef)
	chef.can_move = true
	assert_str(InteractionRules.find_rejection(chef, null, POINT)).is_equal(
		InteractionRules.UNKNOWN_OBJECT
	)
	# With somebody in its arms.
	chef.visual.moves.is_loaded = true
	assert_str(InteractionRules.find_rejection(chef, null, POINT)).is_equal(
		InteractionRules.HANDS_FULL
	)


## What an ingredient uses is not for the chef, and the other way round.
func test_each_object_is_for_its_roles() -> void:
	var object: Interactable = auto_free(Interactable.new())
	object.can_use = func(_player_id: int) -> bool: return false
	add_child(object)
	var chef: Chef = auto_free(CHEF.instantiate())
	var body: PlayerBase = auto_free(PLAYER.instantiate())
	for player: PlayerBase in [chef, body]:
		add_child(player)
		player.can_move = true
		object.roles = Interactable.INGREDIENT if player is Chef else Interactable.CHEF
		assert_str(InteractionRules.find_rejection(player, object, POINT)).is_equal(
			InteractionRules.WRONG_ROLE
		)
		object.roles = Interactable.INGREDIENT | Interactable.CHEF
		assert_str(InteractionRules.find_rejection(player, object, POINT)).is_equal(
			InteractionRules.NOT_AVAILABLE
		)


## What a player runs while its messages are late is not punished, and not more than that.
func test_the_margin_is_what_a_player_runs_in_the_delay() -> void:
	var body: PlayerBase = auto_free(PLAYER.instantiate())
	var reach: float = GameConfig.balance.interact_ray_length
	assert_float(InteractionRules.highest_distance(body)).is_between(reach + 0.5, reach + 1.0)
