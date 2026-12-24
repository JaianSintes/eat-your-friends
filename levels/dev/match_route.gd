class_name MatchRoute
extends CornerInput
## Development: presses the keys of a whole match, always the same: the potato is captured,
## rescued and captured again, and then the others until nobody is free. Each character has its
## steps, and waits for what the host tells about the captures.
## --local-match turns it on, only in debug builds, for five players. It decides nothing: it is
## not a bot. tools/instances.py reads what it prints.

enum Action { WALK, WAIT, GRAB, RESCUE }

const ARGUMENT: String = "--local-match"
## Between two presses of the chef: longer than its wait after a miss.
const PRESS_EVERY: float = 1.5
## The hands of the chef do not reach far: more exact than in the tour.
const EXACT: float = 0.15
## Where each ingredient waits, as x and z.
const POTATO: Vector2 = Vector2(19.0, 4.0)
const CARROT: Vector2 = Vector2(21.8, 5.0)
const MUSHROOM: Vector2 = Vector2(23.5, 6.0)
const STEAK: Vector2 = Vector2(23.5, 3.4)
## Seats of the posts of the station.
const MUSHROOM_SEAT: Vector3 = Vector3(18.3, 0.95, 0.65)
const POTATO_SEAT: Vector3 = Vector3(20.2, 0.95, 0.65)
const CARROT_SEAT: Vector3 = Vector3(22.1, 0.95, 0.65)
## Where the rescued potato appears.
const RESCUED: Vector2 = Vector2(20.2, 1.8)
## From the place where the ingredients appear to the kitchen.
const WAY_IN: PackedVector2Array = [
	Vector2(8.0, 7.4),
	Vector2(10.6, 5.4),
	Vector2(11.6, 5.7),
	Vector2(13.0, 7.5),
	Vector2(14.0, 7.5),
	Vector2(16.4, 5.6),
	Vector2(17.6, 5.2),
]
## From the alley to the kitchen, through the staff room.
const CHEF_WAY_IN: PackedVector2Array = [
	Vector2(36.6, 37.5),
	Vector2(28.8, 32.9),
	Vector2(10.8, 30.8),
	Vector2(5.6, 21.0),
	Vector2(5.9, 16.6),
	Vector2(8.4, 15.7),
	Vector2(8.8, 14.4),
	Vector2(10.2, 5.8),
	Vector2(11.2, 5.3),
	Vector2(13.1, 7.6),
	Vector2(14.0, 7.6),
	Vector2(16.4, 5.6),
	Vector2(17.8, 5.0),
]

## What has been told about the captures: how many times something has happened to somebody.
var beat: int = 0

var _steps: Array[Step] = []
var _next: int = 0
var _until_press: float = 0.0


## Null if the command line does not ask for it.
static func create_if_requested() -> MatchRoute:
	var is_requested: bool = OS.is_debug_build() and OS.get_cmdline_user_args().has(ARGUMENT)
	return MatchRoute.new() if is_requested else null


func _ready() -> void:
	var character: StringName = GameConfig.characters.find_key(_body.data)
	_steps = steps_of(character)
	EventBus.ingredient_grabbed.connect(_on_grabbed)
	EventBus.marinating_started.connect(_on_marinating_started)
	EventBus.ingredient_rescued.connect(_on_rescued)
	EventBus.ingredient_eliminated.connect(_on_eliminated)
	EventBus.match_finished.connect(_on_match_finished)


## The number of each step is the beat that ends it.
static func steps_of(character: StringName) -> Array[Step]:
	match character:
		GameConfig.CHEF:
			return _steps_of_chef()
		&"carrot":
			var steps: Array[Step] = _walk(WAY_IN + PackedVector2Array([CARROT]))
			steps.append(Step.new(Action.WAIT, 2))
			steps.append_array(_walk([Vector2(21.0, 1.9)]))
			steps.append(Step.new(Action.RESCUE, 3, POTATO_SEAT))
			steps.append_array(_walk([CARROT]))
			return steps
		&"mushroom":
			return _walk(WAY_IN + PackedVector2Array([Vector2(21.0, 6.2), MUSHROOM]))
		&"steak":
			return _walk(WAY_IN + PackedVector2Array([STEAK]))
	return _walk(WAY_IN + PackedVector2Array([POTATO]))


func read(delta: float) -> PlayerIntent:
	_until_press -= delta
	if is_finished():
		return PlayerIntent.new()
	var step: Step = _steps[_next]
	if step.action == Action.WALK:
		if not _is_at(step.corner(), EXACT):
			return _walk_to(step.corner())
		_next += 1
		return PlayerIntent.new()
	if beat >= step.until:
		_next += 1
		return PlayerIntent.new()
	return _press_for(step)


## The one that it is doing, or null at the end.
func current() -> Step:
	return null if is_finished() else _steps[_next]


func is_finished() -> bool:
	return _next == _steps.size()


static func _steps_of_chef() -> Array[Step]:
	var steps: Array[Step] = _walk(CHEF_WAY_IN)
	steps.append(Step.new(Action.GRAB, 1, _floor(POTATO)))
	steps.append_array(_walk([Vector2(20.2, 2.0)]))
	steps.append(Step.new(Action.GRAB, 2, POTATO_SEAT))
	steps.append_array(_walk([Vector2(18.6, 5.6)]))
	steps.append(Step.new(Action.WAIT, 3))
	steps.append_array(_walk([Vector2(19.5, 3.0)]))
	# The second capture eliminates the potato: two beats.
	steps.append(Step.new(Action.GRAB, 5, _floor(RESCUED)))
	steps.append_array(_walk([Vector2(21.6, 3.7)]))
	steps.append(Step.new(Action.GRAB, 6, _floor(CARROT)))
	steps.append_array(_walk([Vector2(22.1, 2.0)]))
	steps.append(Step.new(Action.GRAB, 7, CARROT_SEAT))
	steps.append_array(_walk([Vector2(22.3, 5.2)]))
	steps.append(Step.new(Action.GRAB, 8, _floor(MUSHROOM)))
	steps.append_array(_walk([Vector2(18.3, 2.0)]))
	steps.append(Step.new(Action.GRAB, 9, MUSHROOM_SEAT))
	steps.append_array(_walk([Vector2(22.1, 3.4)]))
	# Nobody is free then: the three of them are out.
	steps.append(Step.new(Action.GRAB, 13, _floor(STEAK)))
	return steps


static func _walk(corners: PackedVector2Array) -> Array[Step]:
	var steps: Array[Step] = []
	for corner: Vector2 in corners:
		steps.append(Step.new(Action.WALK, 0, _floor(corner)))
	return steps


static func _floor(corner: Vector2) -> Vector3:
	return Vector3(corner.x, 0.5, corner.y)


func _press_for(step: Step) -> PlayerIntent:
	var intent: PlayerIntent = PlayerIntent.new()
	if step.action == Action.WAIT:
		return intent
	_look_at(step.place)
	if step.action == Action.RESCUE:
		intent.wants_interact = _body.interactor.target != null
	elif _until_press <= 0.0:
		_until_press = PRESS_EVERY
		intent.wants_grab = true
	return intent


func _on_grabbed(player_id: int, captures: int) -> void:
	_note("grabbed", [player_id, captures])


func _on_marinating_started(player_id: int, post_index: int, _duration: float) -> void:
	_note("placed", [player_id, post_index])


func _on_rescued(player_id: int, rescuer_id: int) -> void:
	_note("rescued", [player_id, rescuer_id])


func _on_eliminated(player_id: int, reason: StringName) -> void:
	_note("eliminated", [player_id, reason])


func _on_match_finished(outcomes: Dictionary[int, StringName]) -> void:
	print("MATCH_RESULT %s" % JSON.stringify(outcomes))


func _note(event: String, details: Array) -> void:
	beat += 1
	print("MATCH_EVENT %s %s" % [event, " ".join(details)])


class Step:
	extends RefCounted
	## Something to do, until that beat or until arriving.

	var action: Action
	var until: int
	var place: Vector3

	func _init(what: Action, last_beat: int, where: Vector3 = Vector3.ZERO) -> void:
		action = what
		until = last_beat
		place = where

	func corner() -> Vector2:
		return Vector2(place.x, place.z)
