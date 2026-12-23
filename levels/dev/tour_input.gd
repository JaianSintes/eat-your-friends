class_name TourInput
extends PlayerInput
## Development: presses the keys of a fixed tour through the six zones of the kitchen, and uses
## the test bell. --local-tour=forward or --local-tour=back turns it on, only in debug builds.
## It decides nothing: it is not a bot. tools/instances.py reads what it prints.

const ARGUMENT: String = "--local-tour="
const BACK: String = "back"
## Corners of the tour, as x and z: staff room, storage, annex, alley, cold room, main kitchen
## and dining room.
const CORNERS: PackedVector2Array = [
	Vector2(9.6, 13.4),
	Vector2(9.2, 15.8),
	Vector2(13.2, 16.4),
	Vector2(13.1, 17.6),
	Vector2(12.2, 19.6),
	Vector2(12.4, 24.6),
	Vector2(15.0, 25.0),
	Vector2(16.4, 22.0),
	Vector2(16.8, 18.8),
	Vector2(19.0, 18.8),
	Vector2(20.4, 22.9),
	Vector2(23.2, 22.9),
	Vector2(24.4, 21.0),
	Vector2(26.5, 21.0),
	Vector2(28.0, 22.5),
	Vector2(27.9, 26.5),
	Vector2(29.2, 28.0),
	Vector2(31.0, 28.0),
	Vector2(33.0, 29.2),
	Vector2(33.0, 31.4),
	Vector2(33.6, 28.6),
	Vector2(36.2, 23.0),
	Vector2(36.6, 19.7),
	Vector2(43.4, 19.2),
	Vector2(43.4, 17.6),
	Vector2(39.5, 16.4),
	Vector2(37.0, 15.6),
	Vector2(36.8, 13.4),
	Vector2(35.4, 12.7),
	Vector2(35.2, 6.0),
	Vector2(33.0, 5.5),
	Vector2(27.2, 5.9),
	Vector2(25.8, 6.6),
	Vector2(25.8, 9.9),
	Vector2(24.4, 10.4),
	Vector2(23.2, 7.0),
	Vector2(18.4, 5.2),
	Vector2(16.2, 5.2),
	Vector2(14.4, 7.6),
	Vector2(13.2, 7.9),
	Vector2(12.2, 7.0),
	Vector2(11.0, 5.2),
	Vector2(9.9, 6.2),
]
const BELL_CORNER: Vector2 = Vector2(8.5, 11.7)
const CLOSE_ENOUGH: float = 0.35
## The sprint is let go before the stamina ends, and pressed again later.
const SPRINT_LAP: float = 6.0
const SPRINT_UNTIL: float = 2.0

var is_reversed: bool = false

var _corners: PackedVector2Array = []
var _next: int = 0
var _elapsed: float = 0.0
var _bell: Interactable
var _has_used_bell: bool = false
var _seen_zones: Array[StringName] = []

@onready var _body: PlayerBase = get_parent()


## Null if the command line does not ask for it.
static func create_if_requested() -> TourInput:
	for argument: String in OS.get_cmdline_user_args():
		if OS.is_debug_build() and argument.begins_with(ARGUMENT):
			var tour: TourInput = TourInput.new()
			tour.is_reversed = argument.trim_prefix(ARGUMENT) == BACK
			return tour
	return null


func _ready() -> void:
	_corners = CORNERS.duplicate()
	_corners.append(BELL_CORNER)
	if is_reversed:
		_corners.reverse()


func read(delta: float) -> PlayerIntent:
	_elapsed += delta
	_note_zone()
	var intent: PlayerIntent = PlayerIntent.new()
	if _next == _corners.size():
		return intent
	var here: Vector2 = Vector2(_body.global_position.x, _body.global_position.z)
	var corner: Vector2 = _corners[_next]
	if here.distance_to(corner) > CLOSE_ENOUGH:
		_look_at(Vector3(corner.x, _eye().y, corner.y))
		intent.direction = Vector2(0.0, 1.0)
		intent.wants_sprint = fmod(_elapsed, SPRINT_LAP) < SPRINT_UNTIL
	elif corner == BELL_CORNER and not _has_used_bell:
		_find_bell()
		_look_at(_bell.global_position)
		# While somebody else holds it there is nothing to point at, and the key is let go.
		intent.wants_interact = _body.interactor.target == _bell
	else:
		_next += 1
	return intent


func is_finished() -> bool:
	return _next == _corners.size()


func seen_zones() -> Array[StringName]:
	return _seen_zones


func _eye() -> Vector3:
	return _body.head().global_position


func _look_at(place: Vector3) -> void:
	var line: Vector3 = place - _eye()
	var wanted_pitch: float = atan2(line.y, Vector2(line.x, line.z).length())
	turn(Vector2(yaw - atan2(-line.x, -line.z), pitch - wanted_pitch))


func _find_bell() -> void:
	if _bell != null:
		return
	for node: Node in get_tree().get_nodes_in_group(Interactable.GROUP):
		var object: Interactable = node
		if object.kind == TestBell.KIND:
			_bell = object
			_bell.used.connect(_on_bell_used)


## Only the host says it.
func _on_bell_used(player_id: int) -> void:
	if player_id == _body.player_id and not _has_used_bell:
		_has_used_bell = true
		print("TOUR_BELL")


func _note_zone() -> void:
	var middle: Vector3 = _body.global_position + Vector3.UP * 0.5
	for zone: LevelZone in get_tree().get_nodes_in_group(LevelZone.GROUP):
		if zone.has_point(middle) and not _seen_zones.has(zone.id):
			_seen_zones.append(zone.id)
			print("TOUR_ZONE %s" % zone.id)
