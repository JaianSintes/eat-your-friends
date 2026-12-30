class_name RecipePages
extends PanelContainer
## The recipe book, open: a tab for each ingredient of the match, with its condiments (GDD §6.1),
## and the dishes that the chef can cook (GDD §6.6).
## The match goes on behind it, and going away closes it.

const CLOSE: StringName = &"menu"
## One for each difficulty.
const DISHES: Array[String] = ["UI_RECIPES_EASY", "UI_RECIPES_MEDIUM", "UI_RECIPES_HARD"]
## Metres from the book, over the ones that it can be used from.
const MARGIN: float = 0.8

var _player: PlayerBase
var _book: RecipeBook
var _dressing: DressingLink
var _pages: Dictionary[int, Label] = {}

@onready var _tabs: TabContainer = %Tabs
@onready var _help: Label = %Help


func _ready() -> void:
	hide()
	set_process(false)


## Going away, or being caught or knocked down.
func _process(_delta: float) -> void:
	var is_near: bool = (
		is_instance_valid(_player)
		and _player.can_move
		and not _player.captivity.is_active()
		and not _player.knockdown.is_active()
		and _player.global_position.distance_to(_book.global_position) < _farthest()
	)
	if is_near:
		_write()
	else:
		close()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(CLOSE):
		close()
		get_viewport().set_input_as_handled()


## Of the player of this machine.
func watch(player: PlayerBase, book: RecipeBook, dressing: DressingLink) -> void:
	_player = player
	_book = book
	_dressing = dressing
	for player_id: int in dressing.dressings.player_ids():
		_pages[player_id] = _add_page(PlayerLabel.describe(player_id))
	for difficulty: int in DISHES.size():
		_add_page(tr(DISHES[difficulty])).text = _describe_dishes(difficulty)
	book.interactable.used.connect(_on_used)


func close() -> void:
	hide()
	set_process(false)


## The match is over.
func stop() -> void:
	close()
	_player = null


## The same key turns the page.
func _on_used(player_id: int) -> void:
	if not is_instance_valid(_player) or player_id != _player.player_id:
		return
	if visible:
		_tabs.current_tab = (_tabs.current_tab + 1) % _tabs.get_tab_count()
		return
	var is_chef: bool = _player is Chef
	var action: StringName = (
		InteractionPrompt.ACTION_OF_THE_CHEF if is_chef else InteractionPrompt.ACTION
	)
	_help.text = tr("UI_RECIPES_HELP") % KeyBindings.name_of(action)
	_write()
	show()
	set_process(true)


func _add_page(title: String) -> Label:
	var page: Label = Label.new()
	page.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	page.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tabs.add_child(page)
	_tabs.set_tab_title(page.get_index(), title)
	return page


func _describe_dishes(difficulty: int) -> String:
	var lines: PackedStringArray = []
	for id: StringName in GameConfig.recipes:
		var recipe: RecipeData = GameConfig.recipes[id]
		if recipe.difficulty != difficulty:
			continue
		var names: PackedStringArray = []
		for item: StringName in recipe.ingredients:
			names.append(tr(ItemData.name_key_of(item)))
		var appliance: String = tr(Appliance.NAME_KEY % String(recipe.appliance).to_upper())
		var values: Array[String] = [tr(RecipeData.name_key_of(id)), appliance, ", ".join(names)]
		var dish: String = tr("UI_RECIPES_DISH") % values
		if id != ChefPerks.DISGUISE:
			dish += "\n" + tr(RecipeData.effect_key_of(id))
		lines.append(dish)
	return "\n\n".join(lines)


func _write() -> void:
	for player_id: int in _pages:
		var missing: Array[StringName] = _dressing.dressings.missing_of(player_id)
		var lines: PackedStringArray = [PlayerLabel.character(player_id), ""]
		for condiment: StringName in _dressing.dressings.recipe_of(player_id):
			var text: String = tr(ItemData.name_key_of(condiment))
			lines.append(text if condiment in missing else tr("UI_RECIPES_DONE") % text)
		_pages[player_id].text = "\n".join(lines)


func _farthest() -> float:
	return GameConfig.balance.interact_ray_length + MARGIN
