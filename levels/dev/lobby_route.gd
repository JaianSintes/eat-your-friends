class_name LobbyRoute
extends Node
## Development: chooses in the lobby, and plays that number of matches in a row. In each one,
## everybody is a different character. --local-rounds=<matches> turns it on, only in debug
## builds, for five players. It is not a bot: it always does the same.
## tools/instances.py reads what it prints.

const ARGUMENT: String = "--local-rounds="
const PLAYERS: int = 5
## Seconds between two attempts: the ingredient can still be of who had it before.
const RETRY: float = 0.2
## Seconds with the results on the screen.
const REST: float = 2.0

## Matches that have started in this process.
static var played: int = 0

var _until_retry: float = 0.0


## How many matches the command line asks for. 0 if it does not.
static func find_rounds() -> int:
	for argument: String in OS.get_cmdline_user_args():
		if OS.is_debug_build() and argument.begins_with(ARGUMENT):
			return argument.trim_prefix(ARGUMENT).to_int()
	return 0


static func add_if_requested(lobby: Node) -> void:
	if played < find_rounds():
		lobby.add_child(LobbyRoute.new())


## The match has ended: the host does not wait for the whole time of the results.
static func go_on(match_scene: Node) -> void:
	if not NetSession.is_host() or played >= find_rounds():
		return
	await match_scene.get_tree().create_timer(REST).timeout
	NetSession.ending.return_to_lobby()


## The one of each player in each match, by its place in the lobby.
static func character_for(place: int, round_index: int) -> StringName:
	return GameConfig.CHARACTERS[(place + round_index) % GameConfig.CHARACTERS.size()]


func _ready() -> void:
	NetSession.match_started.connect(_on_match_started)


func _process(delta: float) -> void:
	_until_retry -= delta
	if _until_retry > 0.0 or NetSession.players().size() < PLAYERS:
		return
	_until_retry = RETRY
	var own_id: int = multiplayer.get_unique_id()
	var current: LobbyChoices = NetSession.choices.current
	var wanted: StringName = character_for(NetSession.players().find(own_id), played)
	var is_chef: bool = wanted == GameConfig.CHEF
	var ingredient: StringName = LobbyChoices.NOTHING if is_chef else wanted
	if current.ingredient_of(own_id) != ingredient:
		NetSession.choices.choose_ingredient(ingredient)
	elif current.wants_chef(own_id) != is_chef:
		NetSession.choices.want_chef(is_chef)
	elif not current.is_ready(own_id):
		NetSession.choices.set_ready(true)
	elif NetSession.is_host() and _has_everybody_chosen():
		NetSession.start_match()


## The host is always ready: the chef could still be somebody else.
func _has_everybody_chosen() -> bool:
	var players: PackedInt32Array = NetSession.players()
	var current: LobbyChoices = NetSession.choices.current
	for place: int in players.size():
		var is_chef: bool = character_for(place, played) == GameConfig.CHEF
		if current.wants_chef(players[place]) != is_chef or not current.is_ready(players[place]):
			return false
	return true


func _on_match_started() -> void:
	var own_id: int = multiplayer.get_unique_id()
	var wanted: StringName = character_for(NetSession.players().find(own_id), played)
	played += 1
	print("ROUND %d wanted %s got %s" % [played, wanted, NetSession.character_of(own_id)])
