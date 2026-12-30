class_name MatchScene
extends Node3D
## The match: puts everybody in the kitchen, with the body of its character.

const INGREDIENT: PackedScene = preload("res://entities/player_base/player_base.tscn")
const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")
## Out of the menu. The wheel comes here too, also when it moves a slider of the menu.
const CLOSING_BUTTONS: Array[MouseButton] = [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]

var _players: Dictionary[int, PlayerBase] = {}
var _is_click_outside: bool = false

@onready var _controller: MatchController = $MatchController
@onready var _menu: MatchMenu = %MatchMenu
@onready var _microphone: MicrophoneIcon = %MicrophoneIcon
## Only with the results, that are over the menu.
@onready var _leave: Button = %Leave
@onready var _role: RoleScreen = %RoleScreen
@onready var _prompt: InteractionPrompt = %InteractionPrompt
@onready var _post_label: PostLabel = %PostLabel
@onready var _recipes: RecipePages = %RecipePages
@onready var _trap_label: TrapLabel = %TrapLabel
@onready var _countdowns: Countdowns = %Countdowns
@onready var _ability_label: AbilityLabel = %AbilityLabel
@onready var _stamina: StaminaBar = %StaminaBar
@onready var _slots: ItemSlots = %ItemSlots
@onready var _stain: ScreenStain = %ScreenStain
@onready var _smell_label: SmellLabel = %SmellLabel
@onready var _use_label: UseLabel = %UseLabel
@onready var _mission_label: MissionLabel = %MissionLabel
@onready var _prize_label: PrizeLabel = %PrizeLabel
@onready var _perk_label: PerkLabel = %PerkLabel
@onready var _disguise_label: DisguiseLabel = %DisguiseLabel
@onready var _smoke: SmokeView = $Smoke
@onready var _wheel: ChoiceWheel = %ChoiceWheel
@onready var _voice: VoiceChat = $VoiceChat
@onready var _music: MatchMusic = $Music
@onready var _sounds: MatchSounds = $Sounds
@onready var _spectator: Spectator = $Spectator
@onready var _spectator_label: SpectatorLabel = %SpectatorLabel


func _ready() -> void:
	_leave.pressed.connect(_menu.ask_to_leave)
	_menu.closed.connect(_on_menu_closed)
	_microphone.watch(_voice)
	EventBus.player_left.connect(_remove_player)
	NetSession.everybody_loaded.connect(_on_everybody_loaded)
	EventBus.ingredient_eliminated.connect(_on_out_of_match.unbind(1))
	EventBus.ingredient_escaped.connect(_on_out_of_match)
	_spectator.followed.connect(_on_followed)
	NetSession.services.finale.survivor_started.connect(_on_last_survivor)
	NetSession.services.finale.pulsed.connect(_countdowns.pulse)
	EventBus.match_finished.connect(_on_match_over.unbind(1))
	EventBus.match_aborted.connect(_on_match_over.unbind(1))
	TestBell.add_if_debug(self)
	LevelGaps.fit(get_tree(), GameConfig.ingredient_size.gap_height)
	NetSession.tasks.begin(self, _find_player)
	NetSession.services.exit.begin(self, _find_player)
	NetSession.services.fire.begin()
	var characters: Dictionary[int, StringName] = NetSession.cast()
	var spots: Array[ItemSpot] = NetSession.tasks.spots + TestItems.spots_if_touring()
	spots += ExtinguisherStation.spots(get_tree()) + PrizeLink.spots() + PerkLink.spots()
	NetSession.services.items.begin(self, _find_player, characters, spots)
	NetSession.services.traps.begin(_find_player, characters)
	NetSession.services.extinguisher.begin(_find_player)
	NetSession.services.power.begin()
	NetSession.services.cooking.begin()
	NetSession.services.perks.begin()
	NetSession.services.missions.begin(self, characters)
	NetSession.services.hatch.begin(self, _find_ears)
	NetSession.interaction.begin(self, _find_player)
	var places: SpawnPoints = SpawnPoints.new(get_tree())
	NetSession.capture.begin(_find_player, characters)
	NetSession.services.prizes.begin(_find_player)
	NetSession.services.dressing.begin(characters)
	NetSession.services.eating.begin(_find_player)
	NetSession.services.stuns.begin(_find_player, NetSession.services.items.board)
	if characters.has(multiplayer.get_unique_id()):
		_role.show_character(characters[multiplayer.get_unique_id()])
	_spectator.prepare(characters.keys(), _find_player)
	for player_id: int in characters:
		_add_player(player_id, characters[player_id], places.next_for(characters[player_id]))
	NetSession.services.hideouts.begin(self, _find_player, characters.keys())
	NetSession.services.abilities.begin(_find_player, characters)
	NetSession.services.disguise.begin(_find_player)
	NetSession.services.smell.begin(_find_player, characters)
	_music.begin(_find_ears, _find_chef)
	_stain.watch(_find_ears)
	_smoke.watch(NetSession.services.fire, _find_ears)
	_sounds.begin(_find_player, _find_chef)
	_set_menu_open(not get_window().has_focus())
	MovementReport.add_if_requested(self, _players)
	NetSession.report_loaded()


func _exit_tree() -> void:
	NetSession.services.finish()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if event.is_action_pressed("menu"):
		_set_menu_open(not _menu.visible)
	elif click != null and click.button_index in CLOSING_BUTTONS:
		# When it is let go: the press could also be of an action, that would be done at once.
		if _is_click_outside and not click.pressed:
			_set_menu_open(false)
		_is_click_outside = click.pressed and not PlayerInput.is_captured()


## With the menu open the mouse is free and the character stays still. The match goes on.
func _set_menu_open(is_open: bool) -> void:
	if is_open:
		_menu.open()
	else:
		_menu.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if is_open else Input.MOUSE_MODE_CAPTURED


## With the results on the screen the mouse stays free.
func _on_menu_closed() -> void:
	if _is_over():
		_menu.hide()
	else:
		_set_menu_open(false)


## The machine of each player decides its position: the place only has to be a free one.
func _add_player(player_id: int, character: StringName, place: Marker3D) -> void:
	var is_chef: bool = character == GameConfig.CHEF
	var player: PlayerBase = (CHEF if is_chef else INGREDIENT).instantiate()
	player.data = GameConfig.characters[character]
	player.name = str(player_id)
	add_child(player)
	player.teleport(place.global_position)
	_players[player_id] = player
	var source: PlayerInput = null
	if player_id == multiplayer.get_unique_id():
		source = RouteInput.create_if_requested()
		source.yaw = place.global_rotation.y
		player.add_child(source)
	player.can_move = false
	player.start(player_id, NetSession.movement, source)
	if player.is_local:
		var services: MatchServices = NetSession.services
		player.interactor.pressed.connect(NetSession.interaction.press)
		player.interactor.released.connect(NetSession.interaction.release)
		_prompt.watch(player.interactor)
		_watch_items(player)
		_post_label.watch(player, services)
		_trap_label.watch(player, services)
		player.captivity.struggled.connect(services.traps.struggle)
		_use_label.watch(player, services.uses, services.extinguisher)
		var book: RecipeBook = RecipeBook.find(get_tree())
		if book != null:
			_recipes.watch(player, book, services.dressing)
		_countdowns.is_of_the_chef = is_chef
		player.ability_keys.pressed.connect(services.abilities.press)
		player.ability_keys.holding.connect(services.abilities.hold.bind(true))
		player.ability_keys.tapped.connect(_open_wheel.bind(player))
		_ability_label.watch(player, services.abilities)
		_stamina.watch(player)
		_prize_label.watch(player_id, is_chef, services.prizes)
		if is_chef:
			player.item_keys.use_ended.connect(services.extinguisher.let_go)
			(player as Chef).find_prey = services.eating.find_target.bind(player)
			(player as Chef).grab_pressed.connect(services.eating.press.bind(player))
			(player as Chef).smell_pressed.connect(services.smell.press)
			_smell_label.watch(services.smell, NetSession.capture)
			_perk_label.watch(player as Chef)
			_disguise_label.watch(player as Chef, services.disguise, _wheel)
		else:
			_mission_label.watch(player_id, services.missions, services.skewers)
	_voice.place(player_id, player.head())


## Of the player of this machine.
func _watch_items(player: PlayerBase) -> void:
	var items: ItemLink = NetSession.services.items
	var keys: ItemKeys = player.item_keys
	keys.pockets = items.board.pockets_of(player.player_id)
	keys.slot_chosen.connect(items.choose)
	keys.dropped.connect(items.drop)
	keys.used.connect(
		func() -> void:
			var item: Item = items.board.find(keys.pockets.in_hand())
			NetSession.services.uses.use(item, -player.head().basis.z)
	)
	keys.charge_started.connect(items.charge)
	keys.thrown.connect(func(seconds: float) -> void: items.throw(-player.head().basis.z, seconds))
	_slots.watch(player, items.board)


## To choose what its ability uses.
func _open_wheel(player: PlayerBase) -> void:
	var ability: Ability = player.ability
	_wheel.open(player, ability.options(), ability.option, &"ability", ability.pick)


func _on_everybody_loaded() -> void:
	_controller.change_to(MatchController.PLAYING)
	_role.allow_closing()
	for player: PlayerBase in _players.values():
		player.can_move = true
	NetSession.services.hunger.begin(_find_chef)
	NetSession.services.finale.begin(_find_player, NetSession.cast())
	NetSession.ending.begin(NetSession.capture.rules)


func _find_player(player_id: int) -> PlayerBase:
	return _players.get(player_id)


## Whoever is out hears what it hears who it follows.
func _find_ears() -> PlayerBase:
	var is_out: bool = _spectator.followed_id != Spectator.NOBODY
	return _find_player(_spectator.followed_id if is_out else multiplayer.get_unique_id())


## The matches to test the network do not have one.
func _find_chef() -> Chef:
	for player: PlayerBase in _players.values():
		if player is Chef:
			return player
	return null


func _on_last_survivor(player_id: int, duration: float) -> void:
	_controller.change_to(MatchController.LAST_SURVIVOR)
	_countdowns.start_survivor(duration, player_id == multiplayer.get_unique_id())


## Whoever is out sees and hears the match from another player.
func _on_out_of_match(player_id: int) -> void:
	_voice.add_spectator(player_id)
	_spectator.remove(player_id)
	if player_id == multiplayer.get_unique_id():
		_spectator.start()
		_mission_label.stop()
		_prize_label.stop()
		_role.stop()
	_show_followed()


func _on_followed(player_id: int) -> void:
	if not _is_over():
		_voice.follow(player_id)
	_show_followed()


func _show_followed() -> void:
	if not _is_over():
		_spectator_label.show_player(_spectator.followed_id, _spectator.ingredients_left())


func _is_over() -> bool:
	return _controller.current.name == MatchController.FINISHED


## The results are on the screen: nobody plays, and everybody talks.
func _on_match_over() -> void:
	_controller.change_to(MatchController.FINISHED)
	NetSession.services.stop()
	_countdowns.stop()
	_ability_label.stop()
	_stamina.stop()
	_slots.stop()
	_post_label.stop()
	_trap_label.stop()
	_recipes.stop()
	_stain.stop()
	_smell_label.stop()
	_use_label.stop()
	_mission_label.stop()
	_prize_label.stop()
	_perk_label.stop()
	_disguise_label.stop()
	_smoke.stop()
	for player: PlayerBase in _players.values():
		player.can_move = false
	_prompt.watch(null)
	_spectator.stop()
	_spectator_label.hide()
	_role.stop()
	_voice.stop_placing()
	_music.calm_down()
	_menu.hide()
	_leave.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_process_unhandled_input(false)


func _remove_player(player_id: int) -> void:
	_spectator.remove(player_id)
	_show_followed()
	if _players.has(player_id):
		_players[player_id].queue_free()
		_players.erase(player_id)
