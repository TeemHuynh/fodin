extends Node

const DEFAULT_PORT: int = 7777
const MAX_CLIENTS: int = 100
const WORLD_SCENE_PATH: String = "res://scenes/world_map.tscn"

signal player_connected(peer_id: int)
signal player_disconnected(peer_id: int)
signal server_disconnected

var peer := ENetMultiplayerPeer.new()


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

	# Auto-start as dedicated server when launched with --server or headless export
	if OS.has_feature("dedicated_server") or "--server" in OS.get_cmdline_user_args():
		start_server()


func start_server(port: int = DEFAULT_PORT) -> Error:
	var err: Error = peer.create_server(port, MAX_CLIENTS)
	if err != OK:
		push_error("Failed to start server on port %d: %s" % [port, error_string(err)])
		return err

	multiplayer.multiplayer_peer = peer
	print("[SERVER] Dedicated server listening on port %d" % port)
	get_tree().change_scene_to_file(WORLD_SCENE_PATH)
	return OK


func join_server(address: String = "127.0.0.1", port: int = DEFAULT_PORT) -> Error:
	var err: Error = peer.create_client(address, port)
	if err != OK:
		push_error("Failed to connect to %s:%d: %s" % [address, port, error_string(err)])
		return err

	multiplayer.multiplayer_peer = peer
	print("[CLIENT] Connecting to %s:%d..." % [address, port])
	return OK


func _on_peer_connected(id: int) -> void:
	print("Peer connected: ", id)
	player_connected.emit(id)


func _on_peer_disconnected(id: int) -> void:
	print("Peer disconnected: ", id)
	player_disconnected.emit(id)


func _on_connected_to_server() -> void:
	print("[CLIENT] Connected! Loading world...")
	get_tree().change_scene_to_file(WORLD_SCENE_PATH)


func _on_connection_failed() -> void:
	push_warning("[CLIENT] Connection failed.")
	multiplayer.multiplayer_peer = null


func _on_server_disconnected() -> void:
	push_warning("[CLIENT] Disconnected from server.")
	multiplayer.multiplayer_peer = null
	server_disconnected.emit()
