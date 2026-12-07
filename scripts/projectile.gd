extends Node2D

## Visual + server-authoritative MapleStory projectile (Arrow, Crossbow Bolt,
## Spinning Throwing Star, Spinning Throwing Knife).

var direction: float = 1.0
var speed: float = 560.0
var max_range: float = 400.0
var spin_speed_deg: float = 0.0
var damage: int = 10
var is_crit: bool = false
var is_authoritative: bool = false
var owner_player: Node2D = null

var _traveled: float = 0.0
var _sprite: Sprite2D = null


func setup(
	spawn_pos: Vector2,
	facing: float,
	tex: Texture2D,
	p_speed: float,
	p_range: float,
	p_spin_deg: float,
	p_damage: int,
	p_crit: bool,
	p_authoritative: bool,
	p_owner: Node2D
) -> void:
	global_position = spawn_pos
	direction = 1.0 if facing >= 0.0 else -1.0
	speed = p_speed
	max_range = p_range
	spin_speed_deg = p_spin_deg
	damage = p_damage
	is_crit = p_crit
	is_authoritative = p_authoritative
	owner_player = p_owner
	z_index = 20

	_sprite = Sprite2D.new()
	_sprite.texture = tex
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.scale = Vector2(1.9, 1.9)
	_sprite.flip_h = direction < 0.0
	add_child(_sprite)


func _physics_process(delta: float) -> void:
	var step: float = speed * delta
	global_position.x += direction * step
	_traveled += step

	if _sprite and spin_speed_deg != 0.0:
		_sprite.rotation_degrees += spin_speed_deg * direction * delta

	if _check_enemy_hit():
		queue_free()
		return

	if _traveled >= max_range:
		queue_free()


func _check_enemy_hit() -> bool:
	# Compact projectile hitbox (extends slightly downward so waist-height shots connect with low crawling ants)
	var proj_rect := Rect2(global_position + Vector2(-12.0, -10.0), Vector2(24.0, 44.0))
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not (enemy is Node2D) or not enemy.has_method("take_damage"):
			continue
		var enemy_rect: Rect2 = _get_enemy_rect(enemy)
		if proj_rect.intersects(enemy_rect):
			if is_authoritative:
				enemy.take_damage(damage, is_crit, owner_player)
			return true
	return false


func _get_enemy_rect(enemy: Node2D) -> Rect2:
	var col := enemy.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col and col.shape is RectangleShape2D:
		var sz: Vector2 = (col.shape as RectangleShape2D).size * col.global_scale
		return Rect2(col.global_position - sz * 0.5, sz)
	return Rect2(enemy.global_position - Vector2(16.0, 16.0), Vector2(32.0, 32.0))
