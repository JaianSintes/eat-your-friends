class_name PowerLink
extends Node
## Service of the power cut (GDD §7.8). An ingredient with the key and a knife leaves the whole
## level without light: the dishes stop marinating and the stoves do not burn, until the chef
## gives it back. To use the panel is like using any other object, so it sends nothing: every
## machine does the same when it hears of the use.
##
## It lives with the session, like the other links.

const KEY: StringName = &"panel_key"
const KNIFE: StringName = &"knife"

var items: ItemLink
var fire: FireLink
var capture: CaptureLink
var is_on: bool = true

## Null out of a match, or if the level has none.
var _panel: MainPanel
var _blackout: Blackout


## The level is ready, and InteractionLink has not begun.
func begin() -> void:
	finish()
	_panel = MainPanel.find(get_tree())
	_blackout = Blackout.find(get_tree())
	if _panel == null or _blackout == null:
		return
	_panel.interactable.can_use = _can_use
	_panel.interactable.used.connect(_on_panel_used)
	_panel.show_power(true)


func finish() -> void:
	is_on = true
	fire.has_power = true
	_panel = null
	_blackout = null


func _can_use(player_id: int) -> bool:
	var has_blade: bool = _carries(KNIFE, player_id) or _carries(PrizeLink.HAM_KNIFE, player_id)
	return not is_on or (_carries(KEY, player_id) and has_blade)


func _carries(item: StringName, player_id: int) -> bool:
	return items.board.find_carried(player_id, item) != Pockets.NOTHING


func _on_panel_used(player_id: int) -> void:
	is_on = not is_on
	fire.has_power = is_on
	_panel.show_power(is_on)
	if is_on:
		_blackout.stop()
	else:
		_use_up(KEY, player_id)
		if not _carries(PrizeLink.HAM_KNIFE, player_id):
			_use_up(KNIFE, player_id)
		_blackout.start()
	EventBus.power_changed.emit(is_on, player_id, _panel.global_position)
	if not multiplayer.is_server():
		return
	print("[power] %d turns the light %s" % [player_id, "on" if is_on else "off"])
	capture.rules.is_frozen = not is_on
	if not is_on:
		fire.put_out()


## Later it appears somewhere else.
func _use_up(item: StringName, player_id: int) -> void:
	var number: int = items.board.find_carried(player_id, item)
	if number == Pockets.NOTHING:
		return
	items.board.use_up(number)
	if multiplayer.is_server():
		items.returns.wait(number, GameConfig.balance.item_respawn_consumed_delay)
