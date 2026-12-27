class_name TestCaptivity
extends GdUnitTestSuite
## The body of a captured ingredient: in the arms of the chef, in its post and out of the match.

const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")
const INGREDIENT: PackedScene = preload("res://entities/player_base/player_base.tscn")
const AHEAD: Vector2 = Vector2(0.0, 1.0)

var _link: MovementLink


func before_test() -> void:
	_link = auto_free(MovementLink.new())
	add_child(_link)
	_add_box(Vector3(60.0, 1.0, 60.0), Vector3(0.0, -0.5, 0.0))


## With the chef in this machine and with the chef of another one.
func test_it_follows_the_chef() -> void:
	for is_local: bool in [true, false]:
		var chef: PlayerBase = _add(CHEF, Vector3.ZERO, is_local)
		var prey: PlayerBase = _add(INGREDIENT, Vector3(5.0, 0.0, 5.0), not is_local)
		await _wait(2)
		prey.captivity.be_carried(chef)
		for yaw: float in [0.0, 2.0]:
			for place: Vector3 in [Vector3(0.0, 0.0, 3.0), Vector3(-4.0, 0.0, 1.0)]:
				_put(chef, place, yaw)
				await _wait(3)
				var arms: Vector3 = prey.global_position - chef.global_position
				var forward: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, yaw)
				var expected: Vector3 = forward * Captivity.ARMS_LENGTH
				assert_vector(Vector3(arms.x, 0.0, arms.z)).is_equal_approx(
					expected, Vector3.ONE * 0.02
				)
				assert_float(arms.y).is_between(0.3, 1.0)
		chef.free()
		await _wait(2)
		prey.free()


## It moves in the same frame as the chef, although it was in the scene before.
func test_it_is_not_one_frame_late() -> void:
	const SPEED: float = 6.0
	var prey: PlayerBase = _add(INGREDIENT, Vector3(5.0, 0.0, 5.0), false)
	var chef: PlayerBase = _add(CHEF, Vector3.ZERO, false)
	var now: Array[float] = [0.0]
	chef.sync.clock = func() -> float: return now[0]
	prey.captivity.be_carried(chef)
	for frame: int in 20:
		now[0] += 0.05
		var place: Vector3 = Vector3.RIGHT * SPEED * now[0]
		chef.sync.buffer.add(MovementState.create(now[0], place, Vector2.ZERO, false), now[0])
		# It comes before the next frame, with everybody in the place of the last one.
		await get_tree().process_frame
		assert_float(prey.global_position.x).is_equal_approx(chef.global_position.x, 0.001)
	assert_float(chef.global_position.x).is_greater(3.0)


func test_the_chef_does_not_lose_speed() -> void:
	var chef: Chef = _add(CHEF, Vector3.ZERO, true)
	var prey: PlayerBase = _add(INGREDIENT, Vector3(0.0, 0.0, -1.0), false)
	prey.captivity.be_carried(chef)
	_keys(chef).direction = AHEAD
	await _wait(10)
	var start: float = chef.global_position.z
	await _wait(30)
	assert_float(start - chef.global_position.z).is_equal_approx(chef.walk_speed() * 0.5, 0.05)


## If not, its camera would be on the other side.
func test_it_does_not_go_through_the_wall_in_front_of_the_chef() -> void:
	const WALL: float = -1.0
	_add_box(Vector3(10.0, 4.0, 0.2), Vector3(0.0, 2.0, WALL - 0.1))
	var chef: PlayerBase = _add(CHEF, Vector3.ZERO, true)
	var prey: PlayerBase = _add(INGREDIENT, Vector3(5.0, 0.0, 5.0), false)
	await _wait(2)
	prey.captivity.be_carried(chef)
	_keys(chef).direction = AHEAD
	for _step: int in 30:
		await _wait(1)
		assert_float(prey.global_position.z).is_greater(WALL + Captivity.WALL_MARGIN - 0.05)
	assert_float(chef.global_position.z).is_equal_approx(WALL + chef.data.body_radius, 0.05)


## With a crouched chef it goes lower, but not under the floor.
func test_a_crouched_chef_carries_it_lower() -> void:
	var chef: PlayerBase = _add(CHEF, Vector3.ZERO, true)
	var prey: PlayerBase = _add(INGREDIENT, Vector3(5.0, 0.0, 5.0), false)
	prey.captivity.be_carried(chef)
	await _wait(5)
	var height: float = prey.global_position.y
	_keys(chef).wants_crouch = true
	await _wait(30)
	assert_float(prey.global_position.y).is_between(-0.01, height - 0.3)


func test_it_can_only_look_around() -> void:
	var chef: PlayerBase = _add(CHEF, Vector3.ZERO, false)
	var prey: PlayerBase = _add(INGREDIENT, Vector3(0.0, 0.0, 5.0), true)
	_keys(prey).wants_crouch = true
	prey.set_lit(true)
	await _wait(3)
	prey.captivity.be_carried(chef)
	var place: Vector3 = prey.global_position
	_keys(prey).direction = AHEAD
	_keys(prey).wants_jump = true
	_keys(prey).wants_flashlight = true
	prey.input.turn(Vector2(1.0, 0.2))
	await _wait(10)
	assert_vector(prey.global_position).is_equal_approx(place, Vector3.ONE * 0.01)
	assert_bool(prey.is_lit()).is_false()
	assert_bool(prey.is_crouched).is_false()
	assert_bool(prey.interactor.is_active).is_false()
	assert_float(prey.head().rotation.y).is_equal_approx(-1.0, 0.01)
	assert_float(prey.head().rotation.x).is_equal_approx(-0.2, 0.01)


func test_nothing_collides_with_it() -> void:
	var chef: PlayerBase = _add(CHEF, Vector3.ZERO, false)
	var prey: PlayerBase = _add(INGREDIENT, Vector3(0.0, 0.0, 5.0), true)
	assert_int(prey.collision_layer).is_equal(CollisionLayers.INGREDIENTS)
	prey.captivity.be_carried(chef)
	assert_int(prey.collision_layer).is_equal(0)
	prey.captivity.be_placed(Vector3(0.0, 0.95, 0.1))
	# The chef is in the same place, and does not move it.
	await _wait(10)
	assert_int(prey.collision_layer).is_equal(0)
	assert_vector(prey.global_position).is_equal(Vector3(0.0, 0.95, 0.1))


## Neither the chef nor what it did before being captured.
func test_a_placed_one_stays_in_its_post() -> void:
	var chef: PlayerBase = _add(CHEF, Vector3.ZERO, false)
	var prey: PlayerBase = _add(INGREDIENT, Vector3(0.0, 0.0, 5.0), false)
	prey.set_crouched(true)
	prey.sync.buffer.add(MovementState.create(1.0, Vector3.ZERO, Vector2.ZERO, true), 0.0)
	prey.captivity.be_carried(chef)
	prey.captivity.be_placed(Vector3(3.0, 1.0, 3.0))
	_put(chef, Vector3(9.0, 0.0, 9.0), 1.0)
	await _wait(3)
	assert_vector(prey.global_position).is_equal(Vector3(3.0, 1.0, 3.0))
	assert_bool(prey.visible).is_true()
	assert_bool(prey.is_crouched).is_false()


## Everything that it had comes back, except its look.
func test_a_released_one_moves_again() -> void:
	const PLACE: Vector3 = Vector3(3.0, 0.0, 3.0)
	var chef: PlayerBase = _add(CHEF, Vector3.ZERO, false)
	var prey: PlayerBase = _add(INGREDIENT, Vector3(0.0, 0.0, 5.0), true)
	await _wait(3)
	prey.captivity.be_carried(chef)
	prey.captivity.be_placed(Vector3(3.0, 0.95, 2.0))
	await _wait(3)
	prey.captivity.be_released(PLACE)
	await _wait(3)
	assert_vector(prey.global_position).is_equal_approx(PLACE, Vector3.ONE * 0.02)
	assert_int(prey.collision_layer).is_equal(CollisionLayers.INGREDIENTS)
	assert_bool(prey.is_physics_interpolated()).is_true()
	assert_bool(prey.visual.is_cooked()).is_true()
	_keys(prey).direction = AHEAD
	await _wait(20)
	assert_float(prey.global_position.z).is_less(PLACE.z - 0.5)
	assert_bool(prey.interactor.is_active).is_true()
	# Captured again, it still looks cooked.
	prey.captivity.be_carried(chef)
	prey.captivity.be_placed(PLACE)
	assert_bool(prey.visual.is_cooked()).is_true()


## Its client sends from the new place, and not where it stood before being captured.
func test_the_host_accepts_a_released_one_from_its_new_place() -> void:
	# In the air: in the first steps nothing holds it.
	const PLACE: Vector3 = Vector3(20.0, 0.4, 3.0)
	var owned: PlayerBase = _add(INGREDIENT, Vector3(0.0, 0.0, 5.0), true)
	var copy: PlayerBase = _add(INGREDIENT, Vector3(0.0, 0.0, 5.0), false)
	var sent: Array[MovementState] = []
	var link: CountingLink = CountingLink.new()
	link.on_send = func(state: MovementState, standing: MovementState) -> void:
		sent.append_array([standing, state] if standing != null else [state])
	owned.sync.set("_link", auto_free(link))
	copy.sync.buffer.add(MovementState.create(0.001, Vector3.ZERO, Vector2.ZERO, false), 0.0)
	await _wait(5)
	# Corrected and captured in the same step.
	_link.corrected.emit(Vector3(0.0, 0.0, 5.0))
	for player: PlayerBase in [owned, copy]:
		player.captivity.be_placed(Vector3.UP)
		await _wait(2)
	sent.clear()
	for player: PlayerBase in [owned, copy]:
		player.captivity.be_released(PLACE)
	await _wait(10)
	assert_vector(copy.global_position).is_equal(PLACE)
	assert_array(sent).is_not_empty()
	for state: MovementState in sent:
		assert_float(state.position.distance_to(PLACE)).is_less(0.5)
		assert_bool(copy.sync.check(state)).is_true()


## The chef has another one in its arms when the first one is eliminated in its post.
func test_the_chef_does_not_seem_to_let_go_of_another_one() -> void:
	var chef: PlayerBase = _add(CHEF, Vector3.ZERO, false)
	var first: PlayerBase = _add(INGREDIENT, Vector3(5.0, 0.0, 5.0), false)
	var second: PlayerBase = _add(INGREDIENT, Vector3(-5.0, 0.0, 5.0), false)
	first.captivity.be_carried(chef)
	first.captivity.be_placed(Vector3(3.0, 0.0, 3.0))
	second.captivity.be_carried(chef)
	first.captivity.be_out(Captivity.ELIMINATED)
	assert_bool(chef.visual.moves.is_loaded).is_true()


func test_an_eliminated_one_is_not_seen() -> void:
	var prey: PlayerBase = _add(INGREDIENT, Vector3.ZERO, false)
	prey.captivity.be_out(Captivity.ELIMINATED)
	assert_bool(prey.visible).is_false()
	assert_int(prey.collision_layer).is_equal(0)


## Its client can keep sending: a modified one, or messages that were on their way.
func test_the_host_ignores_its_movement() -> void:
	var chef: PlayerBase = _add(CHEF, Vector3.ZERO, false)
	var prey: PlayerBase = _add(INGREDIENT, Vector3(0.0, 0.0, 5.0), false)
	prey.captivity.be_carried(chef)
	await _wait(2)
	var place: Vector3 = prey.global_position
	for step: int in 5:
		var state: MovementState = MovementState.create(
			step + 1.0, Vector3(0.0, 0.0, 5.0), Vector2.ZERO, false
		)
		_link.received.emit(prey.player_id, state)
		await _wait(1)
	assert_vector(prey.global_position).is_equal_approx(place, Vector3.ONE * 0.01)
	assert_int(prey.sync.corrections).is_equal(0)
	assert_object(prey.sync.buffer.newest()).is_null()


func test_its_client_sends_nothing_and_obeys_no_old_correction() -> void:
	var sent: Array[int] = [0]
	_link.free()
	var link: CountingLink = CountingLink.new()
	link.on_send = func(_state: MovementState, _standing: MovementState) -> void: sent[0] += 1
	_link = auto_free(link)
	add_child(_link)
	var chef: PlayerBase = _add(CHEF, Vector3.ZERO, false)
	var prey: PlayerBase = _add(INGREDIENT, Vector3(0.0, 0.0, 5.0), true)
	await _wait(10)
	assert_int(sent[0]).is_greater(0)
	prey.captivity.be_carried(chef)
	sent[0] = 0
	_link.corrected.emit(Vector3(0.0, 0.0, 5.0))
	assert_float(prey.global_position.z).is_less(1.0)
	await _wait(10)
	assert_int(sent[0]).is_equal(0)


func _wait(steps: int) -> void:
	for _step: int in steps:
		await get_tree().physics_frame
	await get_tree().process_frame


## As the keys or the network would do.
func _put(player: PlayerBase, place: Vector3, yaw: float) -> void:
	player.teleport(place)
	if player.is_local:
		player.input.yaw = yaw
	else:
		player.head().rotation.y = yaw


func _keys(player: PlayerBase) -> PlayerIntent:
	var source: FixedInput = player.input
	return source.keys


func _add(scene: PackedScene, place: Vector3, is_local: bool) -> PlayerBase:
	var player: PlayerBase = auto_free(scene.instantiate())
	add_child(player)
	player.teleport(place)
	var source: FixedInput = null
	if is_local:
		source = FixedInput.new()
		player.add_child(source)
	player.start(1 if scene == CHEF else 2, _link, source)
	return player


func _add_box(size: Vector3, place: Vector3) -> void:
	var block: LevelBlock = auto_free(LevelBlock.new())
	block.size = size
	block.position = place + Vector3.DOWN * size.y * 0.5
	add_child(block)


class CountingLink:
	extends MovementLink
	var on_send: Callable

	func send(state: MovementState, standing: MovementState = null) -> void:
		on_send.call(state, standing)
