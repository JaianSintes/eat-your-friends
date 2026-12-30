class_name DisguiseLabel
extends Label
## The Disguise of the chef of this machine: its key while it has one, and then who it looks like
## and for how long (GDD §5.6). The key opens the wheel to choose.

const ACTION: StringName = &"chef_disguise"

var _chef: Chef
var _disguise: DisguiseLink
var _wheel: ChoiceWheel


func _ready() -> void:
	hide()
	set_process(false)


func _process(_delta: float) -> void:
	var has_one: bool = is_instance_valid(_chef) and _chef.perks.has(ChefPerks.DISGUISE)
	var is_masked: bool = is_instance_valid(_chef) and _chef.is_masked()
	visible = has_one or is_masked
	if is_masked:
		var character: StringName = GameConfig.characters.find_key(_chef.data)
		text = tr("UI_HUD_DISGUISED") % [_name_of(character), ceili(_disguise.left)]
	elif has_one:
		text = tr("UI_HUD_USE") % [KeyBindings.name_of(ACTION), tr("UI_HUD_DISGUISE")]


## Only in the machine of the chef.
func watch(chef: Chef, disguise: DisguiseLink, wheel: ChoiceWheel) -> void:
	_chef = chef
	_disguise = disguise
	_wheel = wheel
	chef.disguise_pressed.connect(_choose)
	set_process(true)


## The match is over.
func stop() -> void:
	set_process(false)
	hide()


func _choose() -> void:
	if not _chef.perks.has(ChefPerks.DISGUISE) or _chef.is_masked():
		return
	var ids: Array[int] = _disguise.options()
	var names: Array[String] = []
	for id: int in ids:
		names.append(_name_of(NetSession.cast()[id]))
	var on_chosen: Callable = func(index: int) -> void: _disguise.ask(ids[index])
	_wheel.open(_chef, names, 0, ACTION, on_chosen)


static func _name_of(character: StringName) -> String:
	var key: String = PlayerLabel.CHARACTER_KEY % String(character).to_upper()
	return TranslationServer.translate(key)
