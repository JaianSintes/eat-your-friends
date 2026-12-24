class_name Spectator
extends Node
## Once out of the match, the local player sees it through the eyes of who is still in play,
## the chef included (GDD §8.5).

## The local player looks through the eyes of that player from now on, or NOBODY.
signal followed(player_id: int)

const NOBODY: int = 0

## Who the local player follows, or NOBODY while it is in play.
var followed_id: int = NOBODY
## The tests give their own: without a window the mouse cannot be captured.
var is_mouse_captured: Callable = PlayerInput.is_captured

## Players in play, in the order in which they are followed.
var _in_play: Array[int] = []
var _find_player: Callable


func _ready() -> void:
	set_process_unhandled_input(false)


func _unhandled_input(event: InputEvent) -> void:
	# With the menu open, the click only closes it.
	if not is_mouse_captured.call():
		return
	if event.is_action_pressed("spectate_next"):
		follow_next(1)
	elif event.is_action_pressed("spectate_previous"):
		follow_next(-1)


## `find_player` gives the PlayerBase of a player, or null.
func prepare(player_ids: Array[int], find_player: Callable) -> void:
	_in_play = player_ids.duplicate()
	_find_player = find_player


## The local player is out. `remove` has already been told.
func start() -> void:
	set_process_unhandled_input(true)
	_follow(NOBODY if _in_play.is_empty() else _in_play[0])


## The results: it goes on looking from there, but it no longer chooses.
func stop() -> void:
	set_process_unhandled_input(false)


## That player is out of the match. Whoever follows it goes on to the next one.
func remove(player_id: int) -> void:
	var index: int = _in_play.find(player_id)
	if index < 0:
		return
	_in_play.remove_at(index)
	if followed_id == player_id:
		_follow(NOBODY if _in_play.is_empty() else _in_play[index % _in_play.size()])


## 1 for the next one and -1 for the previous one.
func follow_next(step: int) -> void:
	if _in_play.size() > 1:
		_follow(_in_play[posmod(_in_play.find(followed_id) + step, _in_play.size())])


## Without the chef.
func ingredients_left() -> int:
	var is_ingredient: Callable = func(id: int) -> bool: return not _find_player.call(id) is Chef
	return _in_play.filter(is_ingredient).size()


func _follow(player_id: int) -> void:
	_set_watched(followed_id, false)
	followed_id = player_id
	_set_watched(followed_id, true)
	followed.emit(player_id)


func _set_watched(player_id: int, is_watched: bool) -> void:
	var player: PlayerBase = _find_player.call(player_id)
	if player != null:
		player.set_watched(is_watched)
