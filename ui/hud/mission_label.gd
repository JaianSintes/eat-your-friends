class_name MissionLabel
extends VBoxContainer
## The mission that the veteran has given to the ingredient of this machine, and what it has just
## said (GDD §8.2).

const MISSION_KEY: String = "MISSION_%s"
## Seconds that what it says lasts.
const NEWS: float = 6.0

var _player_id: int = 0
var _missions: MissionLink
var _skewers: SkewerLink
var _news_left: float = 0.0

@onready var _mission: Label = $Mission
@onready var _news: Label = $News


func _ready() -> void:
	hide()
	set_process(false)


func _process(delta: float) -> void:
	_news_left -= delta
	_news.visible = _news_left > 0.0
	var mission: Mission = _missions.mission_of(_player_id)
	_mission.visible = mission != null
	if mission == null:
		return
	if mission.is_done:
		_mission.text = tr("UI_HUD_MISSION_DONE")
		return
	var asked: Array[StringName] = mission.asked
	var key: String = MISSION_KEY % mission.id.to_upper()
	if mission.id == MissionRules.BRING_SKEWER:
		asked = _skewers.missing_pieces(_player_id)
		if asked.is_empty():
			key = "UI_HUD_MISSION_SKEWER"
	var text: String = tr(key)
	if not asked.is_empty():
		var names: PackedStringArray = []
		for item: StringName in asked:
			names.append(tr(ItemData.name_key_of(item)))
		text = text % ", ".join(names)
	var number: int = _missions.delivered_by(_player_id) + 1
	_mission.text = tr("UI_HUD_MISSION") % [number, text]


## Only in the machine of an ingredient.
func watch(player_id: int, missions: MissionLink, skewers: SkewerLink) -> void:
	_player_id = player_id
	_missions = missions
	_skewers = skewers
	missions.replaced.connect(_say.bind("UI_HUD_MISSION_CHANGED"))
	missions.refused.connect(_say.bind("UI_HUD_MISSION_OVER"))
	show()
	set_process(true)


## The match is over, or this player is out of it.
func stop() -> void:
	set_process(false)
	hide()


func _say(player_id: int, text_key: String) -> void:
	if player_id == _player_id:
		_news.text = tr(text_key)
		_news_left = NEWS
