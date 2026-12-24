class_name SteamTransport
extends SessionTransport
## Connection through the network of Steam. The players find each other in a SteamLobby.

const VIRTUAL_PORT: int = 0

var _host_steam_id: int


## The host does not need the ID.
func _init(host_steam_id: int = 0) -> void:
	_host_steam_id = host_steam_id


func is_available() -> bool:
	return SteamService.is_available


func create_host() -> MultiplayerPeer:
	var peer: SteamMultiplayerPeer = SteamMultiplayerPeer.new()
	return peer if peer.create_host(VIRTUAL_PORT) == OK else null


func create_client() -> MultiplayerPeer:
	var peer: SteamMultiplayerPeer = SteamMultiplayerPeer.new()
	return peer if peer.create_client(_host_steam_id, VIRTUAL_PORT) == OK else null


func account_of(peer: MultiplayerPeer, player_id: int) -> int:
	var steam_peer: SteamMultiplayerPeer = peer
	return steam_peer.get_steam_id_for_peer_id(player_id)
