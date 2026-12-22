class_name SessionTransport
extends RefCounted
## Creates the connection of a session. The rest of the game does not know which one is used.


func is_available() -> bool:
	return false


## Returns null if it cannot be created.
func create_host() -> MultiplayerPeer:
	return null


## Returns null if it cannot be created.
func create_client() -> MultiplayerPeer:
	return null
