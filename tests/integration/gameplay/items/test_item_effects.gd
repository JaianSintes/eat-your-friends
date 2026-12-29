class_name TestItemEffects
extends ItemTestSuite
## What an object does when it hits something, and what is heard (GDD §7.4), between several
## players.

const TOMATO: StringName = &"tomato"
const EGG: StringName = &"egg"
const TARGET: Vector3 = Vector3(0.0, 0.0, -3.0)
const TOMATO_PLACE: Vector3 = Vector3(0.0, 0.0, 1.0)
const AT_THE_TARGET: Vector3 = Vector3(0.0, -0.21, -1.0)

## In all the machines: [object, player], [player, object] and [object, place].
var _breaks: Array[Array] = []
var _stains: Array[Array] = []
var _landings: Array[Array] = []


func before_test() -> void:
	super()
	_breaks.clear()
	_stains.clear()
	_landings.clear()
	EventBus.item_broken.connect(_note_break)
	EventBus.player_stained.connect(_note_stain)
	EventBus.item_landed.connect(_note_landing)


func after_test() -> void:
	EventBus.item_broken.disconnect(_note_break)
	EventBus.player_stained.disconnect(_note_stain)
	EventBus.item_landed.disconnect(_note_landing)
	super()


func test_a_thrown_plate_breaks_against_the_floor() -> void:
	await _break_a_plate(Vector3.INF)


func test_a_thrown_plate_breaks_against_somebody() -> void:
	await _break_a_plate(TARGET)


func test_what_is_used_up_appears_later_in_another_place() -> void:
	var sessions: Array[Node] = await _create_items(2)
	await _take(sessions, 1, PLATE)
	await _throw(sessions[1], Vector3.FORWARD, 0.5)
	assert_bool(await _until(func() -> bool: return _breaks.size() == 2)).is_true()
	# This one leaves its place free, and the others are still in theirs.
	await _take(sessions, 1, KNIFE)
	var delay: float = GameConfig.balance.item_respawn_consumed_delay
	_items(sessions[0])._physics_process(delay - 1.0)
	await _wait_for_the_host()
	assert_bool(_item(sessions[1], PLATE).visible).is_false()
	_items(sessions[0])._physics_process(1.1)
	await _wait_for_the_host()
	for session: Node in sessions:
		assert_bool(_item(session, PLATE).visible).is_true()
		assert_vector(_item(session, PLATE).resting_place()).is_equal(PLACES[KNIFE])
	# It has not fallen there, and it can be taken again.
	assert_array(_landings).is_empty()
	await _take(sessions, 1, PLATE)


## With all the other places taken, it goes back to its own.
func test_without_another_free_place_it_goes_back_to_its_own() -> void:
	var sessions: Array[Node] = await _create_items(1)
	await _take(sessions, 0, PLATE)
	await _throw(sessions[0], Vector3.FORWARD, 0.5)
	assert_bool(await _until(func() -> bool: return _breaks.size() == 1)).is_true()
	_items(sessions[0])._physics_process(GameConfig.balance.item_respawn_consumed_delay + 0.1)
	await _wait_for_the_host()
	assert_vector(_item(sessions[0], PLATE).resting_place()).is_equal(PLACES[PLATE])


func test_a_tomato_stains_who_it_hits() -> void:
	_spots.append(ItemSpot.new(TOMATO, Transform3D(Basis.IDENTITY, TOMATO_PLACE)))
	var sessions: Array[Node] = await _create_items(2)
	var victim: int = _id(sessions[1])
	await _take(sessions, 0, TOMATO)
	_bodies[victim].teleport(TARGET)
	await _wait_for_the_host()
	await _throw(sessions[0], AT_THE_TARGET, 3.0)
	assert_bool(await _until(func() -> bool: return _stains.size() == 2)).is_true()
	assert_array(_stains).contains_exactly([[victim, TOMATO], [victim, TOMATO]])
	assert_array(_breaks).has_size(2)
	assert_bool(_item(sessions[1], TOMATO).visible).is_false()


func test_an_egg_against_the_floor_stains_nobody() -> void:
	_spots.append(ItemSpot.new(EGG, Transform3D(Basis.IDENTITY, TOMATO_PLACE)))
	var sessions: Array[Node] = await _create_items(1)
	await _take(sessions, 0, EGG)
	await _throw(sessions[0], AT_THE_TARGET, 3.0)
	assert_bool(await _until(func() -> bool: return _drops.size() == 1)).is_true()
	assert_array(_stains + _breaks).is_empty()
	assert_bool(_item(sessions[0], EGG).visible).is_true()


## It neither moves nor loses anything.
func test_any_other_object_does_nothing_to_who_it_hits() -> void:
	var sessions: Array[Node] = await _create_items(2)
	var victim: PlayerBase = _bodies[_id(sessions[1])]
	await _take(sessions, 1, SALT)
	await _take(sessions, 0, KNIFE)
	victim.teleport(TARGET)
	await _wait_for_the_host()
	await _throw(sessions[0], AT_THE_TARGET, 3.0)
	assert_bool(await _until(func() -> bool: return _drops.size() == 2)).is_true()
	assert_array(_stains + _breaks).is_empty()
	assert_vector(victim.global_position).is_equal(TARGET)
	assert_bool(victim.knockdown.is_active()).is_false()
	assert_array(_slots(sessions[0], victim.player_id)).is_equal([SALT])


## Each machine hears it when it sees it touch the floor, and only once.
func test_everybody_hears_it_reach_the_floor() -> void:
	var sessions: Array[Node] = await _create_items(2)
	await _take(sessions, 1, PLATE)
	# Dropped it is still whole.
	_items(sessions[1]).drop()
	assert_bool(await _until(func() -> bool: return _landings.size() == 2)).is_true()
	await _wait_for_the_host()
	assert_array(_landings).has_size(2)
	assert_str(_landings[0][0]).is_equal(PLATE)
	var place: Vector3 = _landings[0][1]
	assert_float(place.z).is_equal_approx(-GameConfig.balance.item_drop_distance, 0.05)
	assert_array(_breaks).is_empty()


## From a modified host, or late.
func test_wrong_messages_change_nothing() -> void:
	var sessions: Array[Node] = await _create_items(1)
	var link: ItemLink = _items(sessions[0])
	for number: int in [-1, 0, 99]:
		link.notify_item_broken(number, 1, Vector3.ZERO, 1)
		link.notify_item_returned(number, Vector3.ZERO)
	link.notify_item_broken(1, 1, Vector3.INF, 1)
	link.notify_item_returned(1, Vector3.INF)
	assert_array(_breaks).is_empty()
	assert_vector(_item(sessions[0], SALT).resting_place()).is_equal(PLACES[SALT])


## The first one throws it at the second one, that is there, or at the floor.
func _break_a_plate(target: Vector3) -> void:
	var sessions: Array[Node] = await _create_items(2)
	await _take(sessions, 0, PLATE)
	if target.is_finite():
		_bodies[_id(sessions[1])].teleport(target)
		await _wait_for_the_host()
	await _throw(sessions[0], AT_THE_TARGET, 3.0)
	assert_bool(await _until(func() -> bool: return _breaks.size() == 2)).is_true()
	assert_array(_breaks[0]).is_equal([PLATE, _id(sessions[0])])
	for session: Node in sessions:
		assert_bool(_item(session, PLATE).visible).is_false()
		assert_array(_slots(session, _id(sessions[0]))).is_empty()
	# It is not a tomato, and nobody has dropped it.
	assert_array(_stains + _drops + _landings).is_empty()


func _note_break(item: StringName, player_id: int, _place: Vector3) -> void:
	_breaks.append([item, player_id])


func _note_stain(player_id: int, item: StringName) -> void:
	_stains.append([player_id, item])


func _note_landing(item: StringName, place: Vector3) -> void:
	_landings.append([item, place])
