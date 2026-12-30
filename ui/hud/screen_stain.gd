class_name ScreenStain
extends Control
## What a thrown tomato or egg leaves for a moment on the screen of who it hits (GDD §7.4). Who
## watches that player from its eyes sees it too, so every machine has the ones of everybody.

## Gives the PlayerBase whose eyes are used, or null.
var _find_eyes: Callable = func() -> PlayerBase: return null
var _stains: Dictionary[int, Splashes] = {}


func _ready() -> void:
	hide()
	set_process(false)
	EventBus.player_hit.connect(_on_player_hit.unbind(1))


func _process(delta: float) -> void:
	for player_id: int in _stains.keys():
		_stains[player_id].left -= delta
		if _stains[player_id].left <= 0.0:
			_stains.erase(player_id)
	visible = shown() != null
	set_process(not _stains.is_empty())
	queue_redraw()


func _draw() -> void:
	if shown() != null:
		shown().draw_on(self)


## The one of whose eyes are used, or null.
func shown() -> Splashes:
	var eyes: PlayerBase = _find_eyes.call()
	if eyes == null or (eyes is Chef and (eyes as Chef).perks.has(ChefPerks.TOUGH)):
		return null
	return _stains.get(eyes.player_id)


func watch(find_eyes: Callable) -> void:
	_find_eyes = find_eyes


## The match is over.
func stop() -> void:
	_stains.clear()


func _on_player_hit(player_id: int, item: StringName) -> void:
	var data: ItemData = GameConfig.items[item]
	if data.does_stain():
		_stains[player_id] = Splashes.new(data)
		set_process(true)
