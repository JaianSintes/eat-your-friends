class_name ItemBoard
extends RefCounted
## The objects of a match and who carries each one, as this machine knows it. The number of each
## object is its place in the list, from 1: the same one in every machine.

const NOBODY: int = 0
## Metres. Closer than this to a place, an object is in it.
const SAME_PLACE: float = 0.3

## Gives the PlayerBase of a player, or null.
var find_player: Callable = func(_player_id: int) -> PlayerBase: return null

## Where an object can appear, from its ItemData.
var find_places: Callable = func(_data: ItemData) -> Array[Vector3]: return []

var _items: Array[Item] = []
var _pockets: Dictionary[int, Pockets] = {}


func add_player(player_id: int, slots: int) -> void:
	_pockets[player_id] = Pockets.new(slots)


## Returns its number.
func add(item: Item) -> int:
	_items.append(item)
	return _items.size()


func next_number() -> int:
	return _items.size() + 1


func items() -> Array[Item]:
	return _items


## The ones of that kind that are in their place, for anybody to take.
func placed(id: StringName) -> Array[Item]:
	return _items.filter(
		func(item: Item) -> bool: return item.id == id and item.status == Item.Status.PLACED
	)


## Null if there is none with that number, or if it is used up.
func find(number: int) -> Item:
	var is_there: bool = number > 0 and number <= _items.size()
	if not is_there or _items[number - 1].status == Item.Status.GONE:
		return null
	return _items[number - 1]


## Where that object goes back to: its origin or, if it is used up, another free place of its zones.
func find_way_back(number: int) -> Vector3:
	var item: Item = _items[number - 1]
	var its_own: Vector3 = item.origin.origin
	if item.status != Item.Status.GONE:
		return its_own
	var others: Array[Vector3] = find_places.call(item.data)
	others = others.filter(
		func(place: Vector3) -> bool: return not place.is_equal_approx(its_own) and _is_free(place)
	)
	return its_own if others.is_empty() else others.pick_random()


## Also if it was used up. False if there is none with that number.
func put_back(number: int, place: Vector3) -> bool:
	if number <= 0 or number > _items.size():
		return false
	take_out(number)
	_items[number - 1].appear_at(place)
	return true


## Null if that player does not play.
func pockets_of(player_id: int) -> Pockets:
	return _pockets.get(player_id)


## The number of one of that kind in any of its slots, or Pockets.NOTHING.
func find_carried(player_id: int, id: StringName) -> int:
	if _pockets.has(player_id):
		for number: int in _pockets[player_id].all():
			if find(number).id == id:
				return number
	return Pockets.NOTHING


func can_take(player_id: int, item: Item) -> bool:
	return item.status == Item.Status.PLACED and has_room(player_id)


## False if it cannot carry it.
func give(number: int, player_id: int) -> bool:
	if not _pockets.has(player_id) or not _pockets[player_id].add(number):
		return false
	_show_hand(player_id)
	return true


## A new one of that kind, that only exists once: the one before disappears from wherever it was.
## Returns its number, or Pockets.NOTHING if that player cannot carry it.
func refill(id: StringName, player_id: int) -> int:
	for index: int in _items.size():
		if _items[index].id == id:
			put_back(index + 1, _items[index].origin.origin)
			return index + 1 if give(index + 1, player_id) else Pockets.NOTHING
	return Pockets.NOTHING


func has_room(player_id: int) -> bool:
	return _pockets.has(player_id) and _pockets[player_id].has_room()


func choose(player_id: int, slot: int) -> void:
	if _pockets.has(player_id) and _pockets[player_id].select(slot):
		_show_hand(player_id)


## Nobody carries it any more.
func take_out(number: int) -> void:
	for player_id: int in _pockets:
		if _pockets[player_id].remove(number):
			_show_hand(player_id)


func use_up(number: int) -> void:
	take_out(number)
	_items[number - 1].be_gone()


## All of that kind disappear.
func use_up_all(id: StringName) -> void:
	for index: int in _items.size():
		if _items[index].id == id:
			use_up(index + 1)


func _is_free(place: Vector3) -> bool:
	return not _items.any(
		func(item: Item) -> bool:
			var is_there: bool = item.resting_place().distance_to(place) < SAME_PLACE
			return item.status == Item.Status.PLACED and is_there
	)


## Only what is in its hand is seen.
func _show_hand(player_id: int) -> void:
	var pockets: Pockets = _pockets[player_id]
	var body: PlayerBase = find_player.call(player_id)
	for number: int in pockets.all():
		find(number).be_carried(body, number == pockets.in_hand())
