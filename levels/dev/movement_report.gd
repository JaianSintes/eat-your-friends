class_name MovementReport
extends Node
## Development: measures how the others move in this machine and prints it.
## --local-report=<seconds> turns it on, only in debug builds. tools/instances.py reads it.

const ARGUMENT: String = "--local-report="
## Everybody loads the scene and the clocks are estimated in the first moments.
const WARM_UP: float = 2.0

var _duration: float = 0.0
var _elapsed: float = 0.0
var _players: Dictionary[int, PlayerBase]
var _last: Dictionary[int, Vector3] = {}
var _speeds: PackedFloat64Array = []
var _starved: int = 0
var _sampled: int = 0
## The counts when the tour ends: standing at the end there are no cuts to see, and those frames
## would hide the ones of the route. Negative until then.
var _starved_at_end: int = -1
var _sampled_at_end: int = -1


static func add_if_requested(scene: Node, players: Dictionary[int, PlayerBase]) -> void:
	for argument: String in OS.get_cmdline_user_args():
		if OS.is_debug_build() and argument.begins_with(ARGUMENT):
			var report: MovementReport = MovementReport.new()
			report._duration = argument.trim_prefix(ARGUMENT).to_float()
			report._players = players
			# After the players, so that it sees where they are in this frame.
			scene.add_child(report)
			if LobbyRoute.find_rounds() > 0:
				# Another match comes after it: the time of the command line is the longest one.
				EventBus.match_finished.connect(report._finish.unbind(1), CONNECT_ONE_SHOT)


func _process(delta: float) -> void:
	_elapsed += delta
	for player_id: int in _players:
		var player: PlayerBase = _players[player_id]
		if player.is_local:
			continue
		var place: Vector3 = player.global_position
		var step: Vector3 = place - _last.get(player_id, place)
		_last[player_id] = place
		if _elapsed > WARM_UP and delta > 0.0:
			_speeds.append(Vector2(step.x, step.z).length() / delta)
	if _elapsed <= WARM_UP:
		_starved = _count("starved")
		_sampled = _count("sampled")
	elif _elapsed > WARM_UP + _duration:
		_finish()
	elif _sampled_at_end < 0 and _has_finished_tour():
		_starved_at_end = _count("starved")
		_sampled_at_end = _count("sampled")


## Share of the frames in which another player seems to stop.
func starved_percent() -> float:
	var has_ended: bool = _sampled_at_end >= 0
	var starved: int = (_starved_at_end if has_ended else _count("starved")) - _starved
	var sampled: int = (_sampled_at_end if has_ended else _count("sampled")) - _sampled
	return 100.0 * starved / maxi(sampled, 1)


func _finish() -> void:
	# The end of the match can come after the longest time.
	if not is_processing():
		return
	set_process(false)
	_speeds.sort()
	var corrections: int = 0
	for player: PlayerBase in _players.values():
		corrections += player.sync.corrections
	var result: Dictionary = {
		"round_trip_ms": _round_trip(),
		"starved_percent": starved_percent(),
		"median_speed": _speeds[_speeds.size() >> 1] if not _speeds.is_empty() else 0.0,
		"highest_speed": _speeds[-1] if not _speeds.is_empty() else 0.0,
		"corrections": corrections,
	}
	print("MOVE_RESULT %s" % JSON.stringify(result))


## The one of this machine.
func _has_finished_tour() -> bool:
	for player: PlayerBase in _players.values():
		var tour: TourInput = player.input as TourInput
		if tour != null:
			return tour.is_finished()
	return false


func _count(field: StringName) -> int:
	var total: int = 0
	for player: PlayerBase in _players.values():
		var count: int = player.sync.buffer.get(field)
		total += count
	return total


## The slowest one. 0 if the transport does not know it.
func _round_trip() -> float:
	var peer: ENetMultiplayerPeer = multiplayer.multiplayer_peer as ENetMultiplayerPeer
	var slowest: float = 0.0
	if peer != null:
		for peer_id: int in multiplayer.get_peers():
			var connection: ENetPacketPeer = peer.get_peer(peer_id)
			var trip: float = connection.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)
			slowest = maxf(slowest, trip)
	return slowest
