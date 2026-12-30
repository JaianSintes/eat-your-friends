class_name TourInput
extends CornerInput
## Development: presses the keys of a fixed tour through the six zones of the kitchen, hides in a
## locker, uses the test bell, and takes and throws one of the objects around it.
## --local-tour=forward or --local-tour=back turns it on, only in debug builds. It decides nothing:
## it is not a bot.
## tools/instances.py reads what it prints.

const ARGUMENT: String = "--local-tour="
const BACK: String = "back"
## Corners of the tour, as x and z: staff room, storage, annex, alley, cold room, main kitchen
## and dining room.
const CORNERS: PackedVector2Array = [
	Vector2(9.6, 13.4),
	Vector2(9.2, 15.8),
	Vector2(5.4, 16.0),
	Vector2(2.8, 17.8),
	LOCKER_CORNER,
	Vector2(2.9, 17.7),
	Vector2(5.5, 15.9),
	Vector2(9.3, 15.8),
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
const LOCKER_CORNER: Vector2 = Vector2(2.4, 19.5)
## Each player has its own one.
const LOCKER: String = "Locker%d"
## Metres in front of it, the height where it is pointed at, and seconds between two presses of
## the key: the answer of the host arrives before.
const LOCKER_FRONT: float = 0.95
const LOCKER_MIDDLE: float = 0.6
const LOCKER_LAP: float = 1.0
## The sprint is let go before the stamina ends, and pressed again later.
const SPRINT_LAP: float = 6.0
const SPRINT_UNTIL: float = 2.0
## Across the dining room, and how much it charges the throw.
const THROW_TOWARDS: Vector3 = Vector3(6.0, 0.6, 9.0)
const THROW_CHARGE: float = 0.3

var is_reversed: bool = false

var _corners: PackedVector2Array = []
var _next: int = 0
var _elapsed: float = 0.0
var _bell: Interactable
var _has_used_bell: bool = false
## It has let the key of the throw go, and what it threw has already fallen.
var _has_let_go: bool = false
var _has_thrown: bool = false
var _seen_zones: Array[StringName] = []
var _locker: Hideout
## It has been inside, and then it has come out.
var _has_hidden: bool = false
var _has_used_locker: bool = false


## Null if the command line does not ask for it.
static func create_if_requested() -> TourInput:
	if not is_requested():
		return null
	var tour: TourInput = TourInput.new()
	tour.is_reversed = ARGUMENT + BACK in OS.get_cmdline_user_args()
	return tour


static func is_requested() -> bool:
	var arguments: Array = Array(OS.get_cmdline_user_args())
	return (
		OS.is_debug_build()
		and arguments.any(func(argument: String) -> bool: return argument.begins_with(ARGUMENT))
	)


func _ready() -> void:
	_corners = CORNERS.duplicate()
	_corners.append(BELL_CORNER)
	if is_reversed:
		_corners.reverse()
	EventBus.item_dropped.connect(_on_item_thrown)
	EventBus.item_broken.connect(_on_item_thrown)


func read(delta: float) -> PlayerIntent:
	_elapsed += delta
	_note_zone()
	var intent: PlayerIntent = PlayerIntent.new()
	if _next == _corners.size():
		return intent
	var corner: Vector2 = _corners[_next]
	if _locker != null and not _has_used_locker:
		intent = _use_locker()
	elif not _is_at(corner):
		intent = _walk_to(corner)
		intent.wants_sprint = fmod(_elapsed, SPRINT_LAP) < SPRINT_UNTIL
	elif corner == LOCKER_CORNER and not _has_used_locker:
		_find_locker()
	elif corner == BELL_CORNER and not _has_used_bell:
		_find_bell()
		_look_at(_bell.global_position)
		# While somebody else holds it there is nothing to point at, and the key is let go.
		intent.wants_interact = _body.interactor.target == _bell
	elif corner == BELL_CORNER and not _has_thrown and _body.item_keys.pockets != null:
		intent = _throw_something()
	else:
		_next += 1
	return intent


func is_finished() -> bool:
	return _next == _corners.size()


func seen_zones() -> Array[StringName]:
	return _seen_zones


func _find_locker() -> void:
	var players: Array = Array(NetSession.players())
	players.sort()
	# Out of a session there is only one player.
	var locker_name: String = LOCKER % (maxi(players.find(_body.player_id), 0) + 1)
	for hideout: Hideout in get_tree().get_nodes_in_group(Hideout.GROUP):
		if hideout.name == locker_name:
			_locker = hideout


func _use_locker() -> PlayerIntent:
	var intent: PlayerIntent = PlayerIntent.new()
	var is_inside: bool = _body.captivity.is_active()
	if _has_hidden and not is_inside:
		_has_used_locker = true
		print("TOUR_LOCKER")
		return intent
	_has_hidden = is_inside
	var front: Vector3 = _locker.to_global(Vector3.BACK * LOCKER_FRONT)
	if not is_inside:
		if not _is_at(Vector2(front.x, front.z)):
			return _walk_to(Vector2(front.x, front.z))
		_look_at(_locker.to_global(Vector3.UP * LOCKER_MIDDLE))
	intent.wants_interact = fmod(_elapsed, LOCKER_LAP) < LOCKER_LAP * 0.5
	return intent


## The first object that nobody has taken yet. Its hands are free when it arrives.
func _throw_something() -> PlayerIntent:
	var intent: PlayerIntent = PlayerIntent.new()
	if _has_let_go:
		return intent
	if _body.item_keys.pockets.in_hand() != Pockets.NOTHING:
		_look_at(THROW_TOWARDS)
		intent.holds_throw = _body.item_keys.charge() < THROW_CHARGE
		_has_let_go = not intent.holds_throw
		return intent
	var nearest: Item = null
	for id: StringName in TestItems.PLACES:
		for item: Item in NetSession.services.items.board.placed(id):
			var place: Vector3 = item.interactable.global_position
			if nearest == null or _way_to(place) < _way_to(nearest.interactable.global_position):
				nearest = item
	if nearest != null:
		_look_at(nearest.interactable.global_position)
		intent.wants_interact = _body.interactor.target == nearest.interactable
	return intent


func _way_to(place: Vector3) -> float:
	return place.distance_to(_eye())


## Only the host says where it falls.
func _on_item_thrown(item: StringName, player_id: int, _place: Vector3) -> void:
	if player_id == _body.player_id and not _has_thrown:
		_has_thrown = true
		print("TOUR_THROW %s" % item)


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
