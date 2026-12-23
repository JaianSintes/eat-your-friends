class_name MatchScene
extends Node3D
## The match. For now, everybody is an ingredient that walks through the kitchen.

const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")
const SPAWN_GROUP: StringName = &"spawn_ingredient"

var _players: Dictionary[int, PlayerBase] = {}

@onready var _leave: Button = %Leave
@onready var _waiting: Label = %Waiting
@onready var _prompt: InteractionPrompt = %InteractionPrompt
@onready var _voice: VoiceChat = $VoiceChat


func _ready() -> void:
	_leave.pressed.connect(NetSession.leave)
	EventBus.player_left.connect(_remove_player)
	NetSession.everybody_loaded.connect(_on_everybody_loaded)
	NetSession.movement.reset()
	NetSession.interaction.begin(self, func(id: int) -> PlayerBase: return _players.get(id))
	TestBell.add_if_debug(self)
	var player_ids: PackedInt32Array = NetSession.players()
	for index: int in player_ids.size():
		_add_player(player_ids[index], index)
	_set_menu_open(not get_window().has_focus())
	MovementReport.add_if_requested(self, _players)
	NetSession.report_loaded()


func _exit_tree() -> void:
	NetSession.interaction.finish()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu"):
		_set_menu_open(PlayerInput.is_captured())
	elif event is InputEventMouseButton and event.is_pressed():
		_set_menu_open(false)


## With the menu open the mouse is free and the character stays still. The match goes on.
func _set_menu_open(is_open: bool) -> void:
	_leave.visible = is_open
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if is_open else Input.MOUSE_MODE_CAPTURED


## The machine of each player decides its position: the place only has to be a free one.
func _add_player(player_id: int, index: int) -> void:
	var places: Array[Node] = get_tree().get_nodes_in_group(SPAWN_GROUP)
	var place: Marker3D = places[index % places.size()]
	var player: PlayerBase = PLAYER.instantiate()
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
		player.interactor.pressed.connect(NetSession.interaction.press)
		player.interactor.released.connect(NetSession.interaction.release)
		_prompt.watch(player.interactor)
	_voice.place(player_id, player.head())


func _on_everybody_loaded() -> void:
	_waiting.hide()
	for player: PlayerBase in _players.values():
		player.can_move = true


func _remove_player(player_id: int) -> void:
	if _players.has(player_id):
		_players[player_id].queue_free()
		_players.erase(player_id)
