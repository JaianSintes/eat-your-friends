class_name TaskRoute
extends CornerInput
## Development: presses the keys of a match where the ingredients do the four tasks and escape,
## always in the same way. The chef stays in its place.
## --local-tasks turns it on, only in debug builds, for five players, and the host needs
## --local-seed=SEED: the places of the tasks are the ones of that draw. It decides nothing: it
## is not a bot. tools/instances.py reads what it prints.

const ARGUMENT: String = "--local-tasks"
## It draws Fuse1, FusePanel1, Grate2, Lever2, Switch2 and Switch3. tools/instances.py has it too.
const SEED: int = 105
## What ends the step of taking the fuse. The rest end with their task.
const FUSE_TAKEN: StringName = &"fuse_taken"
const EXACT: float = 0.15
## From the place where the ingredients appear to the staff room.
const WAY_OUT: PackedVector2Array = [Vector2(7.2, 11.5), Vector2(8.7, 14.4)]
## From the staff room to the loading bay.
const TO_BAY: PackedVector2Array = [
	Vector2(8.3, 15.7), Vector2(6.0, 17.0), Vector2(5.9, 21.2), Vector2(9.7, 28.8)
]
const TO_GRATE: PackedVector2Array = [Vector2(8.3, 15.7), Vector2(6.0, 17.0), Vector2(1.1, 23.5)]
const TO_FUSE: PackedVector2Array = [
	Vector2(9.4, 15.0),
	Vector2(9.9, 15.8),
	Vector2(12.8, 16.7),
	Vector2(12.5, 20.0),
	Vector2(13.4, 24.5),
	Vector2(14.6, 24.4),
	Vector2(15.9, 22.4),
	Vector2(15.8, 16.0),
]
const TO_PANEL: PackedVector2Array = [
	Vector2(23.2, 17.5),
	Vector2(26.8, 18.5),
	Vector2(27.9, 18.4),
	Vector2(29.0, 15.0),
	Vector2(32.3, 13.0),
	Vector2(32.5, 8.0),
	Vector2(32.8, 2.8),
]
const TO_DINING_SWITCH: PackedVector2Array = [
	Vector2(26.0, 6.8),
	Vector2(25.7, 9.8),
	Vector2(24.5, 9.8),
	Vector2(22.7, 7.6),
	Vector2(17.0, 5.6),
	Vector2(14.0, 7.4),
	Vector2(13.0, 7.3),
	Vector2(11.3, 5.6),
	Vector2(7.6, 3.7),
	Vector2(1.1, 1.0),
]
const FROM_DINING_SWITCH: PackedVector2Array = [
	Vector2(7.6, 3.7),
	Vector2(8.4, 7.2),
	Vector2(9.5, 14.8),
	Vector2(9.9, 15.8),
	Vector2(12.8, 16.7),
	Vector2(12.6, 17.8),
	Vector2(10.6, 20.8),
	Vector2(9.6, 28.8),
]
## From the door of the staff room, under the shutter.
const TO_EXIT: PackedVector2Array = [
	Vector2(9.4, 30.5), Vector2(7.6, 31.7), Vector2(1.3, 35.7), Vector2(-2.1, 35.75)
]

var _steps: Array[Step] = []
var _next: int = 0
## Tasks completed, and FUSE_TAKEN.
var _done: Array[StringName] = []


## Null if the command line does not ask for it.
static func create_if_requested() -> TaskRoute:
	var is_requested: bool = OS.is_debug_build() and OS.get_cmdline_user_args().has(ARGUMENT)
	return TaskRoute.new() if is_requested else null


func _ready() -> void:
	var character: StringName = GameConfig.characters.find_key(_body.data)
	_steps = steps_of(character)
	EventBus.task_item_picked_up.connect(_on_picked_up)
	EventBus.task_completed.connect(_on_completed)
	EventBus.exit_opened.connect(func(seconds: float) -> void: _print("opened", [seconds]))
	EventBus.ingredient_escaped.connect(func(id: int) -> void: _print("escaped", [id]))
	EventBus.match_finished.connect(_on_match_finished)


static func steps_of(character: StringName) -> Array[Step]:
	match character:
		GameConfig.CHEF:
			return []
		&"carrot":
			return (
				_walk(WAY_OUT + TO_GRATE)
				+ _use(Vector3(0.2, 1.0, 23.5), TaskBoard.GRATE)
				+ _walk([Vector2(1.1, 28.5)])
				+ _use(Vector3(0.27, 1.0, 28.5), TaskBoard.TWIN_SWITCHES)
				+ _walk(PackedVector2Array([Vector2(5.9, 28.4), Vector2(9.2, 29.4)]) + TO_EXIT)
			)
		&"steak":
			return (
				_walk(WAY_OUT + TO_FUSE)
				+ _use(Vector3(15.0, 0.25, 16.0), FUSE_TAKEN)
				+ _walk(TO_PANEL)
				+ _use(Vector3(33.7, 1.0, 2.8), TaskBoard.FUSE)
				+ _walk(TO_DINING_SWITCH)
				+ _use(Vector3(0.27, 1.6, 1.0), TaskBoard.TWIN_SWITCHES)
				+ _walk(FROM_DINING_SWITCH + TO_EXIT)
			)
		&"mushroom":
			var to_lever: PackedVector2Array = [
				Vector2(12.2, 33.9), Vector2(21.8, 37.4), Vector2(25.0, 40.9)
			]
			var back: PackedVector2Array = [
				Vector2(18.8, 38.7), Vector2(9.4, 34.9), Vector2(1.3, 35.7), TO_EXIT[-1]
			]
			return (
				_walk(WAY_OUT + TO_BAY + to_lever)
				+ _use(Vector3(25.0, 0.95, 41.7), TaskBoard.FREIGHT_LIFT)
				+ _walk(back)
			)
	var to_lift: PackedVector2Array = [
		Vector2(10.9, 30.9), Vector2(23.5, 31.5), Vector2(37.0, 32.4), Vector2(37.0, 31.2)
	]
	var from_lift: PackedVector2Array = [
		Vector2(37.0, 32.4),
		Vector2(23.5, 32.8),
		Vector2(12.0, 33.2),
		Vector2(1.3, 35.7),
		TO_EXIT[-1]
	]
	return (
		_walk(WAY_OUT + TO_BAY + to_lift)
		+ _use(Vector3(37.0, 0.95, 30.3), TaskBoard.FREIGHT_LIFT)
		+ _walk(from_lift)
	)


func read(_delta: float) -> PlayerIntent:
	if is_finished():
		return PlayerIntent.new()
	var step: Step = _steps[_next]
	if step.until.is_empty():
		var corner: Vector2 = Vector2(step.place.x, step.place.z)
		if not _is_at(corner, EXACT):
			return _walk_to(corner)
		_next += 1
		return PlayerIntent.new()
	if _done.has(step.until):
		_next += 1
		return PlayerIntent.new()
	_look_at(step.place)
	var intent: PlayerIntent = PlayerIntent.new()
	# The switch cannot be used once pressed: the key is let go, and pressed again if it resets.
	intent.wants_interact = _body.interactor.target != null
	return intent


## The one that it is doing, or null at the end.
func current() -> Step:
	return null if is_finished() else _steps[_next]


func is_finished() -> bool:
	return _next == _steps.size()


## Something has happened to the tasks.
func note(what: StringName) -> void:
	_done.append(what)


static func _walk(corners: PackedVector2Array) -> Array[Step]:
	var steps: Array[Step] = []
	for corner: Vector2 in corners:
		steps.append(Step.new(Vector3(corner.x, 0.0, corner.y)))
	return steps


static func _use(place: Vector3, until: StringName) -> Array[Step]:
	return [Step.new(place, until)]


func _on_picked_up(task: StringName, player_id: int, _place: Vector3) -> void:
	note(FUSE_TAKEN)
	_print("taken", [task, player_id])


func _on_completed(task: StringName, player_ids: PackedInt32Array) -> void:
	note(task)
	_print("completed", [task, player_ids])


func _on_match_finished(outcomes: Dictionary[int, StringName]) -> void:
	print("MATCH_RESULT %s" % JSON.stringify(outcomes))


func _print(event: String, details: Array) -> void:
	print("MATCH_EVENT %s %s" % [event, " ".join(details)])


class Step:
	extends RefCounted
	## To walk to a place, or to use what is there until something happens.

	var place: Vector3
	## Empty if it is only walking.
	var until: StringName

	func _init(where: Vector3, last: StringName = &"") -> void:
		place = where
		until = last
