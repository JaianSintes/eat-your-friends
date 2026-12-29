class_name TestItemSlots
extends GdUnitTestSuite
## What the player sees of what it carries (GDD §8.2).

const SLOTS: PackedScene = preload("res://ui/hud/item_slots.tscn")
const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")
const ID: int = 1

var _slots: ItemSlots
var _player: PlayerBase
var _keys: ItemKeys
var _board: ItemBoard
var _locale: String


func before_test() -> void:
	_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("es")
	_slots = auto_free(SLOTS.instantiate())
	add_child(_slots)
	_player = auto_free(PLAYER.instantiate())
	add_child(_player)
	_keys = _player.item_keys
	_board = ItemBoard.new()
	_board.add_player(ID, 3)
	_keys.pockets = _board.pockets_of(ID)


func after_test() -> void:
	TranslationServer.set_locale(_locale)


func test_out_of_a_match_it_is_hidden() -> void:
	assert_bool(_slots.visible).is_false()
	_slots.watch(_player, _board)
	await get_tree().process_frame
	assert_bool(_slots.visible).is_true()
	_slots.stop()
	await get_tree().process_frame
	assert_bool(_slots.visible).is_false()


## Out of the match it would look like the slots of who is followed.
func test_who_is_captured_or_out_has_no_slots() -> void:
	_slots.watch(_player, _board)
	_player.captivity.be_placed(Vector3.ZERO)
	await get_tree().process_frame
	assert_bool(_slots.visible).is_false()
	_player.captivity.be_released(Vector3.ZERO)
	await get_tree().process_frame
	assert_bool(_slots.visible).is_true()
	_player.captivity.be_out(Captivity.ESCAPED)
	await get_tree().process_frame
	assert_bool(_slots.visible).is_false()


func test_each_slot_says_what_it_has() -> void:
	_slots.watch(_player, _board)
	_give(&"salt")
	_give(&"rubber_band")
	await get_tree().process_frame
	assert_array(_texts()).is_equal(["1 · Sal", "2 · Goma elástica", "3 · —"])
	assert_array(_marked()).is_equal([1])
	_board.choose(ID, 2)
	await get_tree().process_frame
	assert_array(_marked()).is_equal([2])


func test_the_bar_is_only_seen_while_it_charges() -> void:
	_slots.watch(_player, _board)
	_give(&"salt")
	var bar: ProgressBar = _slots.get_node("Charge")
	await get_tree().process_frame
	assert_float(bar.modulate.a).is_equal(0.0)
	var intent: PlayerIntent = PlayerIntent.new()
	_keys.update(0.1, intent, true)
	intent.holds_throw = true
	_keys.update(0.1, intent, true)
	_keys.update(GameConfig.balance.throw_charge_time * 0.5, intent, true)
	await get_tree().process_frame
	assert_float(bar.modulate.a).is_equal(1.0)
	assert_float(bar.value).is_equal_approx(0.5, 0.01)


## A new match, with another role.
func test_it_can_watch_somebody_else() -> void:
	_slots.watch(_player, _board)
	_board.add_player(ID + 1, 2)
	_keys.pockets = _board.pockets_of(ID + 1)
	_slots.watch(_player, _board)
	await get_tree().process_frame
	assert_int(_lines().size()).is_equal(2)


func _give(id: StringName) -> void:
	var number: int = _board.next_number()
	var item: Item = auto_free(Item.create(number, ItemSpot.new(id, Transform3D.IDENTITY)))
	add_child(item)
	_board.add(item)
	_board.give(number, ID)


func _lines() -> Array[Label]:
	var lines: Array[Label] = []
	lines.assign(
		_slots.get_children().filter(
			func(node: Node) -> bool: return node is Label and not node.is_queued_for_deletion()
		)
	)
	return lines


func _texts() -> Array:
	return _lines().map(func(line: Label) -> String: return line.text)


func _marked() -> Array[int]:
	var marked: Array[int] = []
	for index: int in _lines().size():
		if _lines()[index].theme_type_variation == ItemSlots.MARKED:
			marked.append(index)
	return marked
