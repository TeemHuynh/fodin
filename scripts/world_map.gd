extends Node2D

@export var player_scene: PackedScene = preload("res://scenes/player.tscn")
@onready var players_container: Node2D = $Players


func _ready() -> void:
	if not multiplayer.is_server():
		return

	NetworkManager.player_connected.connect(_spawn_player)
	NetworkManager.player_disconnected.connect(_despawn_player)

	# Spawn any clients that finished connecting before the scene loaded
	for peer_id in multiplayer.get_peers():
		_spawn_player(peer_id)


func _spawn_player(peer_id: int) -> void:
	if players_container.has_node(str(peer_id)):
		return

	var player := player_scene.instantiate()
	player.name = str(peer_id)
	players_container.add_child(player)
	player.global_position = Vector2(randf_range(-150.0, 150.0), 100.0)
	print("[SERVER] Spawned player for peer ", peer_id)


func _despawn_player(peer_id: int) -> void:
	if players_container.has_node(str(peer_id)):
		players_container.get_node(str(peer_id)).queue_free()
		print("[SERVER] Despawned player for peer ", peer_id)
