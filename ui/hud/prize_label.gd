class_name PrizeLabel
extends Label
## What the prizes of the veteran are doing to the player of this machine: which one it has got,
## and how long each one lasts (GDD §8.2). For the chef, only that somebody has slipped.

## Seconds that the news of a prize last.
const NEWS: float = 6.0

var _player_id: int = 0
var _is_chef: bool = false
var _prizes: PrizeLink
var _news: String = ""
var _news_left: float = 0.0


func _ready() -> void:
	hide()
	set_process(false)


func _process(delta: float) -> void:
	_news_left -= delta
	var lines: PackedStringArray = []
	if _is_chef:
		if not _prizes.slippery_left.is_empty():
			lines.append(tr("UI_HUD_SLIPPED"))
	else:
		lines = _find_lines()
	text = "\n".join(lines)
	visible = not lines.is_empty()


## Of the player of this machine.
func watch(player_id: int, is_chef: bool, prizes: PrizeLink) -> void:
	_player_id = player_id
	_is_chef = is_chef
	_prizes = prizes
	prizes.given.connect(_on_given)
	set_process(true)


## The match is over, or this player is out of it.
func stop() -> void:
	set_process(false)
	hide()


func _find_lines() -> PackedStringArray:
	var lines: PackedStringArray = []
	if _news_left > 0.0:
		lines.append(tr("UI_HUD_PRIZE") % tr(_news))
	if _prizes.film_left.has(_player_id):
		lines.append(tr("UI_HUD_INVISIBLE") % ceili(_prizes.film_left[_player_id]))
	if _prizes.buttered.has(_player_id):
		lines.append(tr("UI_HUD_BUTTERED"))
	if _prizes.slippery_left.has(_player_id):
		lines.append(tr("UI_HUD_SLIPPERY") % ceili(_prizes.slippery_left[_player_id]))
	if _prizes.extra_captures.has(_player_id):
		lines.append(tr("UI_HUD_PRESERVED"))
	var has_ham: bool = (
		_prizes.items.board.find_carried(_player_id, PrizeLink.HAM_KNIFE) != Pockets.NOTHING
	)
	if has_ham and _prizes.ham_left > 0.0:
		var name_of_it: String = tr(ItemData.name_key_of(PrizeLink.HAM_KNIFE))
		lines.append(tr("UI_HUD_ABILITY_WAIT") % [name_of_it, ceili(_prizes.ham_left)])
	return lines


func _on_given(player_id: int, prize: StringName) -> void:
	if player_id == _player_id:
		_news = ItemData.name_key_of(prize)
		_news_left = NEWS
