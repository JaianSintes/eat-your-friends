class_name LocalTransport
extends SessionTransport
## ENet inside one PC, without Steam. Only for development and CI.

## Not the network address: so the firewall does not ask, and nobody else can connect.
const ADDRESS: String = "127.0.0.1"
const DEFAULT_PORT: int = 45480
const MAX_PORT: int = 65535
## Extra connections, so that who does not fit gets an answer instead of silence.
const SPARE_CONNECTIONS: int = 4
## ENet gives up on its own after 5 to 30 seconds. With a much longer limit, only
## `disconnect_timeout` decides, as in the other transports.
const ENET_TIMEOUT_MS: int = 120_000
const ENET_RETRIES: int = 32
## ENet discards unreliable packets on purpose when the answers get slower, up to all of them,
## and who only loses its heartbeats would seem disconnected. Without deceleration it never does.
const THROTTLE_INTERVAL_MS: int = 5000
const THROTTLE_ACCELERATION: int = 2
const THROTTLE_DECELERATION: int = 0

var _port: int


func _init(port: int = DEFAULT_PORT) -> void:
	_port = port


static func is_allowed(is_debug_build: bool) -> bool:
	return is_debug_build


func is_available() -> bool:
	return is_allowed(OS.is_debug_build())


func create_host() -> MultiplayerPeer:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	peer.set_bind_ip(ADDRESS)
	var clients: int = SessionRoster.MAX_PLAYERS - 1 + SPARE_CONNECTIONS
	if peer.create_server(_port, clients) != OK:
		return null
	# A weak reference: the peer would never be freed if its own signal kept it.
	peer.peer_connected.connect(LocalTransport._on_client_connected.bind(weakref(peer)))
	return peer


func create_client() -> MultiplayerPeer:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	if peer.create_client(ADDRESS, _port) != OK:
		return null
	_extend_timeout(peer, SessionLink.HOST_ID)
	return peer


static func _on_client_connected(client_id: int, host: WeakRef) -> void:
	var peer: ENetMultiplayerPeer = host.get_ref()
	_extend_timeout(peer, client_id)
	# ENet also tells the client, so both directions are covered.
	peer.get_peer(client_id).throttle_configure(
		THROTTLE_INTERVAL_MS, THROTTLE_ACCELERATION, THROTTLE_DECELERATION
	)


static func _extend_timeout(peer: ENetMultiplayerPeer, peer_id: int) -> void:
	peer.get_peer(peer_id).set_timeout(ENET_RETRIES, ENET_TIMEOUT_MS, ENET_TIMEOUT_MS)
