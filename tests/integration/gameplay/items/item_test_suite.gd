class_name ItemTestSuite
extends TaskTestSuite
## A match with some objects between a host and its clients (GDD §7.4).

const SALT: StringName = &"salt"
const PLATE: StringName = &"plate"
const KNIFE: StringName = &"knife"
const FUSE: StringName = &"fuse"
const BAND: StringName = &"rubber_band"
const PLACES: Dictionary[StringName, Vector3] = {
	SALT: Vector3(-0.8, 0.0, -1.0),
	PLATE: Vector3(0.0, 0.0, -1.0),
	KNIFE: Vector3(0.8, 0.0, -1.0),
	FUSE: Vector3(-0.8, 0.0, 1.0),
	BAND: Vector3(0.8, 0.0, 1.0),
}

## In all the machines, as [object, player, place].
var _drops: Array[Array] = []
## Seconds of the host.
var _now: float = 100.0


func before_test() -> void:
	super()
	_drops.clear()
	EventBus.item_dropped.connect(_note_drop)


func after_test() -> void:
	EventBus.item_dropped.disconnect(_note_drop)
	super()


func _create_items(count: int) -> Array[Node]:
	_add_floor()
	for id: StringName in PLACES:
		_spots.append(ItemSpot.new(id, Transform3D(Basis.IDENTITY, PLACES[id])))
	var sessions: Array[Node] = await _create_match(count, {})
	_items(sessions[0]).charges.clock = func() -> float: return _now
	return sessions


func _slots(session: Node, player_id: int) -> Array[StringName]:
	var board: ItemBoard = _items(session).board
	var ids: Array[StringName] = []
	for number: int in board.pockets_of(player_id).all():
		ids.append(board.find(number).id)
	return ids


func _note_drop(item: StringName, player_id: int, place: Vector3) -> void:
	_drops.append([item, player_id, place])
