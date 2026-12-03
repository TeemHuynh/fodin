extends Node2D

@export var player_scene: PackedScene = preload("res://scenes/player.tscn")
@export var ant_scene: PackedScene = preload("res://scenes/ant.tscn")
@export var max_ants: int = 4
@export var edge_margin: float = 30.0  # Keeps ants from spawning right on a ledge
@export var ant_half_height: float = 12.0

@onready var players_container: Node2D = $Players
@onready var enemies_container: Node2D = $Enemies

var _ant_counter: int = 0


func _ready() -> void:
	if not multiplayer.is_server():
		return

	NetworkManager.player_connected.connect(_spawn_player)
	NetworkManager.player_disconnected.connect(_despawn_player)

	for peer_id in multiplayer.get_peers():
		_spawn_player(peer_id)

	for i in range(max_ants):
		_spawn_ant_random()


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


func _get_random_surface_point() -> Vector2:
	var surfaces := get_tree().get_nodes_in_group("spawn_surfaces")
	if surfaces.is_empty():
		return Vector2(0.0, 100.0)

	var surface: Node2D = surfaces.pick_random()
	var col := surface.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if not col or not (col.shape is RectangleShape2D):
		return surface.global_position

	var size: Vector2 = col.shape.size * col.global_scale
	var half_w: float = maxf(0.0, (size.x * 0.5) - edge_margin)
	var random_x: float = col.global_position.x + randf_range(-half_w, half_w)
	var surface_top_y: float = col.global_position.y - (size.y * 0.5) - ant_half_height

	return Vector2(random_x, surface_top_y)


func _spawn_ant_random() -> void:
	_ant_counter += 1
	var ant := ant_scene.instantiate()
	ant.name = "Ant_%d" % _ant_counter
	ant.global_position = _get_random_surface_point()
	enemies_container.add_child(ant)

	ant.tree_exited.connect(_on_ant_died)


func _on_ant_died() -> void:
	if not is_inside_tree() or not multiplayer.is_server():
		return
	await get_tree().create_timer(4.0).timeout
	if is_inside_tree():
		_spawn_ant_random()
