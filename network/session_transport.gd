class_name SessionTransport
extends RefCounted
## Creates the connection of a session, and knows who cannot come back to it. The rest of the
## game does not know which one is used.

const UNKNOWN: int = 0

var _expelled: Array[int] = []


func is_available() -> bool:
	return false


## Returns null if it cannot be created.
func create_host() -> MultiplayerPeer:
	return null


## Returns null if it cannot be created.
func create_client() -> MultiplayerPeer:
	return null


## Who that player is, to know it if it comes back with another network ID. Only on the host.
## Without accounts there is no way: it is the network ID. UNKNOWN if there is no
## answer.
func account_of(_peer: MultiplayerPeer, player_id: int) -> int:
	return player_id


func expel(peer: MultiplayerPeer, player_id: int) -> void:
	_expelled.append(account_of(peer, player_id))


## Nobody else has to pay for an account that is not known.
func is_expelled(peer: MultiplayerPeer, player_id: int) -> bool:
	var account: int = account_of(peer, player_id)
	return account != UNKNOWN and _expelled.has(account)
