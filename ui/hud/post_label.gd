class_name PostLabel
extends Label
## What is left to do with who is in the post that the local player has in front (GDD §6.1), or what
## there is in an appliance (GDD §6.6).

const USE: StringName = &"use_item"
const EAT: StringName = &"grab"

var _player: PlayerBase
var _capture: CaptureLink
var _dressing: DressingLink
var _board: ItemBoard
var _cooking: CookingLink


func _ready() -> void:
	hide()
	set_process(false)


func _process(_delta: float) -> void:
	var post: StationPost = _find_post()
	var player_id: int = CaptureLink.NOBODY
	if post != null:
		player_id = _capture.find_in_post(post.ingredient)
	if player_id == CaptureLink.NOBODY:
		text = _describe_appliance()
		visible = not text.is_empty()
		return
	visible = true
	match _capture.status_of(player_id):
		CaptureRules.Status.PLACED:
			text = _describe_missing(_dressing.dressings.missing_of(player_id))
		CaptureRules.Status.MARINATING:
			text = tr("UI_HUD_POST_MARINATING")
		_:
			text = tr("UI_HUD_POST_READY")
			if Chef.is_seen_as(_player):
				var use: Array[String] = [KeyBindings.name_of(EAT), tr("UI_HUD_POST_EAT")]
				text += "\n" + tr("UI_HUD_USE") % use


## Of the player of this machine.
func watch(player: PlayerBase, services: MatchServices) -> void:
	_player = player
	_capture = services.capture
	_dressing = services.dressing
	_board = services.items.board
	_cooking = services.cooking
	set_process(true)


## The match is over.
func stop() -> void:
	set_process(false)
	hide()


## The chef does not have to point at it: it reaches it as it does to place somebody.
func _find_post() -> StationPost:
	if not is_instance_valid(_player) or not _player.can_use_objects():
		return null
	if Chef.is_seen_as(_player):
		return StationPost.find_in_front_of(_player, _player.global_position, _player.input.yaw)
	var target: Interactable = _player.interactor.target
	return null if target == null else target.get_parent() as StationPost


## Empty if there is none in front, or nothing in it.
func _describe_appliance() -> String:
	if not is_instance_valid(_player) or not _player.can_use_objects():
		return ""
	var target: Interactable = _player.interactor.target
	var appliance: Appliance = _cooking.find_in_front_of(_player)
	if appliance == null and target != null:
		appliance = target.get_parent() as Appliance
	if appliance == null:
		return ""
	var its_name: String = tr(appliance.name_key())
	var cooking: Cooking = appliance.cooking
	match cooking.status:
		Cooking.Status.FILLING:
			var names: PackedStringArray = []
			for item: StringName in cooking.contents:
				names.append(tr(ItemData.name_key_of(item)))
			return tr("UI_HUD_APPLIANCE") % [its_name, ", ".join(names)]
		Cooking.Status.COOKING:
			var dish: String = tr(RecipeData.name_key_of(cooking.recipe))
			return tr("UI_HUD_APPLIANCE_COOKING") % [its_name, dish, ceili(cooking.remaining)]
		Cooking.Status.READY:
			var dish: String = tr(RecipeData.name_key_of(cooking.recipe))
			return tr("UI_HUD_APPLIANCE_READY") % [its_name, dish]
	return its_name if Chef.is_seen_as(_player) else ""


## With the key, if the chef has one of them in its hand.
func _describe_missing(missing: Array[StringName]) -> String:
	var names: PackedStringArray = []
	for condiment: StringName in missing:
		names.append(tr(ItemData.name_key_of(condiment)))
	var line: String = tr("UI_HUD_POST_MISSING") % ", ".join(names)
	var item: Item = _board.find(_player.item_keys.pockets.in_hand())
	if not Chef.is_seen_as(_player) or item == null or not item.id in missing:
		return line
	var use: String = tr("UI_HUD_POST_DRESS") % tr(ItemData.name_key_of(item.id))
	return line + "\n" + tr("UI_HUD_USE") % [KeyBindings.name_of(USE), use]
