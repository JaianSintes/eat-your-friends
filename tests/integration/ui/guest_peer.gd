class_name GuestPeer
extends MultiplayerPeerExtension
## A connection of a client that carries nothing, to see a screen as somebody that is not the
## host.

var _id: int


func _init(id: int) -> void:
	_id = id


func _get_unique_id() -> int:
	return _id


func _get_connection_status() -> ConnectionStatus:
	return CONNECTION_CONNECTED


func _is_server() -> bool:
	return false


func _get_available_packet_count() -> int:
	return 0


func _poll() -> void:
	pass


func _close() -> void:
	pass
