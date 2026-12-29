class_name TestTaskRoute
extends GdUnitTestSuite
## The route of tools/instances.py --tasks is not blocked for anybody, and each key is pressed
## in front of its object. The tasks themselves are not done here: nobody else plays.

const KITCHEN: PackedScene = preload("res://levels/kitchen/kitchen.tscn")
const INGREDIENT: PackedScene = preload("res://entities/player_base/player_base.tscn")
const ID: int = 1
const HURRY: int = 32
## Seconds between two keys, at most.
const LONGEST: float = 25.0

var _level: Node3D
var _movement: MovementLink
var _tasks: TaskLink
var _door: ExitDoor


func before() -> void:
	Engine.time_scale = HURRY
	Engine.physics_ticks_per_second *= HURRY


func after() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second /= HURRY


func before_test() -> void:
	_level = auto_free(KITCHEN.instantiate())
	add_child(_level)
	_movement = auto_free(MovementLink.new())
	add_child(_movement)
	_tasks = auto_free(TaskLink.new())
	add_child(_tasks)
	_tasks.prepare(TaskRoute.SEED)
	_tasks.begin(_level, func(_id: int) -> PlayerBase: return null)
	for object: TaskObject in _level.find_children("*", "TaskObject", true, false):
		var interactable: Interactable = object.get_node("Interactable")
		interactable.can_use = func(_id: int) -> bool: return true
		if object is LiftLever:
			# The hatch is open, and who holds the lever can still point at it.
			interactable.users = PackedInt32Array([ID])
	for spot: ItemSpot in _tasks.spots:
		_level.add_child(Item.create(1, spot))
	for door: ExitDoor in _level.find_children("*", "ExitDoor", true, false):
		_door = door
	_door.open()


func after_test() -> void:
	_tasks.finish()


func test_every_ingredient_reaches_its_tasks_and_the_exit() -> void:
	var used: Array[StringName] = []
	for character: StringName in GameConfig.CHARACTERS:
		if character != GameConfig.CHEF:
			await _check_route(character, used)
	for task: StringName in TaskBoard.ALL:
		assert_array(used).contains([task])


func _check_route(character: StringName, used: Array[StringName]) -> void:
	var player: PlayerBase = _add(character)
	var route: TaskRoute = player.input
	var waited: float = 0.0
	while not route.is_finished() and waited < LONGEST:
		await get_tree().physics_frame
		waited += get_physics_process_delta_time()
		var step: TaskStep = route.current()
		if step == null or step.until.is_empty():
			continue
		# The view turns in the next step.
		await get_tree().physics_frame
		await get_tree().physics_frame
		var target: Interactable = player.interactor.target
		(
			assert_object(target)
			. override_failure_message("%s does not point at %s" % [character, step.until])
			. is_not_null()
		)
		if target != null:
			var item: Item = target.get_parent() as Item
			var task: StringName = TaskBoard.FUSE
			if item == null:
				task = (target.get_parent() as TaskObject).task
			else:
				assert_str(item.id).is_equal(TaskBoard.FUSE)
			assert_str(task).is_equal(TaskBoard.FUSE if item != null else step.until)
			assert_bool(item != null).is_equal(step.until == TaskRoute.FUSE_TAKEN)
			used.append(task)
		route.note(step.until)
		waited = 0.0
	(
		assert_bool(_door.find_crossing().has(player))
		. override_failure_message("%s stopped at %s" % [character, player.global_position])
		. is_true()
	)
	player.free()


func _add(character: StringName) -> PlayerBase:
	var player: PlayerBase = INGREDIENT.instantiate()
	player.data = GameConfig.characters[character]
	var route: TaskRoute = TaskRoute.new()
	player.add_child(route)
	_level.add_child(player)
	var places: SpawnPoints = SpawnPoints.new(get_tree())
	player.teleport(places.next_for(character).global_position)
	player.start(ID, _movement, route)
	return player
