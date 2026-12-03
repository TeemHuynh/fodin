extends Node2D

@export var player_scene: PackedScene = preload("res://scenes/player.tscn")
@export var ant_scene: PackedScene = preload("res://scenes/ant.tscn")

@onready var players_container: Node2D = $Players
@onready var enemies_container: Node2D = $Enemies

# Platform spawn coordinates (X, Y)
const ANT_SPAWN_POINTS: Array[Vector2] = [
	Vector2(-250.0, 160.0),  # Ground (left)
	Vector2(250.0, 160.0),   # Ground (right)
	Vector2(0.0, 30.0),      # Platform1
]

var _ant_counter: int = 0


func _ready() -> void:
	if not multiplayer.is_server():
		return

	NetworkManager.player_connected.connect(_spawn_player)
	NetworkManager.player_disconnected.connect(_despawn_player)

	for peer_id in multiplayer.get_peers():
		_spawn_player(peer_id)

	# Spawn initial ants on the server
	for spawn_pos in ANT_SPAWN_POINTS:
		_spawn_ant(spawn_pos)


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


func _spawn_ant(spawn_pos: Vector2) -> void:
	_ant_counter += 1
	var ant := ant_scene.instantiate()
	ant.name = "Ant_%d" % _ant_counter
	ant.global_position = spawn_pos
	enemies_container.add_child(ant)
	
	# Automatically respawn this ant 4 seconds after it dies
	ant.tree_exited.connect(_on_ant_died.bind(spawn_pos))


func _on_ant_died(spawn_pos: Vector2) -> void:
	if not is_inside_tree() or not multiplayer.is_server():
		return
	await get_tree().create_timer(4.0).timeout
	if is_inside_tree():
		_spawn_ant(spawn_pos)
