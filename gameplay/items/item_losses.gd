class_name ItemLosses
extends RefCounted
## What a player loses without wanting to, and where it falls (GDD §7.4). Only the host decides it.

signal lost(number: int, player_id: int, place: Vector3)

## Null out of a match, and in the machines of the others.
var board: ItemBoard


func _init() -> void:
	EventBus.ingredient_grabbed.connect(_lose_all.unbind(1))
	EventBus.ingredient_eliminated.connect(_lose_all.unbind(1))
	EventBus.ingredient_escaped.connect(_lose_all)
	EventBus.ingredient_knocked_down.connect(_lose_the_active_one)
	EventBus.chef_stunned.connect(_lose_all.unbind(1))
	EventBus.player_left.connect(_lose_all)


func _lose_all(player_id: int) -> void:
	if board != null and board.pockets_of(player_id) != null:
		_lose(player_id, board.pockets_of(player_id).all())


## What it keeps in the other slots, the fuse too, stays with it (B3-D61).
func _lose_the_active_one(player_id: int) -> void:
	if board == null or board.pockets_of(player_id) == null:
		return
	var pockets: Pockets = board.pockets_of(player_id)
	var active: int = pockets.in_hand()
	_lose(player_id, pockets.all().filter(func(number: int) -> bool: return number == active))


## They fall where the host last heard that this player was: its body can be in the arms of the
## chef already.
func _lose(player_id: int, numbers: Array[int]) -> void:
	var body: PlayerBase = board.find_player.call(player_id)
	if numbers.is_empty() or body == null:
		return
	var ground: ItemGround = ItemGround.new(body.get_world_3d())
	var feet: Vector3 = body.sync.latest_place()
	for index: int in numbers.size():
		var place: Vector3 = feet
		if index > 0:
			var way: Vector3 = Vector3.BACK.rotated(Vector3.UP, TAU * index / numbers.size())
			var knees: Vector3 = feet + Vector3.UP * body.data.body_height_crouched * 0.5
			place = ground.find_room(knees, way * GameConfig.balance.item_loss_distance)
		lost.emit(numbers[index], player_id, ground.find_landing(place))
