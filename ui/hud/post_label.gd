class_name PostLabel
extends Label
## What is left to do with who is in the post that the local player has in front (GDD §6.1).

const USE: StringName = &"use_item"
const EAT: StringName = &"grab"

var _player: PlayerBase
var _capture: CaptureLink
var _dressing: DressingLink
var _board: ItemBoard


func _ready() -> void:
	hide()
	set_process(false)


func _process(_delta: float) -> void:
	var post: StationPost = _find_post()
	var player_id: int = CaptureLink.NOBODY
	if post != null:
		player_id = _capture.find_in_post(post.ingredient)
	visible = player_id != CaptureLink.NOBODY
	if not visible:
		return
	match _capture.status_of(player_id):
		CaptureRules.Status.PLACED:
			text = _describe_missing(_dressing.dressings.missing_of(player_id))
		CaptureRules.Status.MARINATING:
			text = tr("UI_HUD_POST_MARINATING")
		_:
			text = tr("UI_HUD_POST_READY")
			if _player is Chef:
				var use: Array[String] = [KeyBindings.name_of(EAT), tr("UI_HUD_POST_EAT")]
				text += "\n" + tr("UI_HUD_USE") % use


## Of the player of this machine.
func watch(player: PlayerBase, services: MatchServices) -> void:
	_player = player
	_capture = services.capture
	_dressing = services.dressing
	_board = services.items.board
	set_process(true)


## The match is over.
func stop() -> void:
	set_process(false)
	hide()


## The chef does not have to point at it: it reaches it as it does to place somebody.
func _find_post() -> StationPost:
	if not is_instance_valid(_player) or not _player.can_use_objects():
		return null
	if _player is Chef:
		return StationPost.find_in_front_of(_player, _player.global_position, _player.input.yaw)
	var target: Interactable = _player.interactor.target
	return null if target == null else target.get_parent() as StationPost


## With the key, if the chef has one of them in its hand.
func _describe_missing(missing: Array[StringName]) -> String:
	var names: PackedStringArray = []
	for condiment: StringName in missing:
		names.append(tr(ItemData.name_key_of(condiment)))
	var line: String = tr("UI_HUD_POST_MISSING") % ", ".join(names)
	var item: Item = _board.find(_player.item_keys.pockets.in_hand())
	if not _player is Chef or item == null or not item.id in missing:
		return line
	var use: String = tr("UI_HUD_POST_DRESS") % tr(ItemData.name_key_of(item.id))
	return line + "\n" + tr("UI_HUD_USE") % [KeyBindings.name_of(USE), use]
