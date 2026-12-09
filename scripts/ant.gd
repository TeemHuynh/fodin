extends CharacterBody2D

@export var move_speed: float = 90.0
@export var max_hp: int = 18
@export var current_hp: int = 18
@export var facing_dir: int = 1:  # 1 = right, -1 = left
	set(value):
		facing_dir = value
		if is_node_ready() and sprite:
			sprite.flip_h = facing_dir < 0
@export var exp_reward: int = 15

@export_group("Aggro")
@export var chase_speed: float = 135.0
@export var aggro_duration: float = 6.0

@export_group("Knockback")
@export var knockback_threshold_pct: float = 0.35  # 35% of 18 HP = 7+ dmg to knock back
@export var knockback_speed: float = 220.0
@export var knockback_duration: float = 0.18

@export_group("Contact Damage")
@export var contact_damage: int = 12
@export var contact_range_x: float = 36.0
@export var contact_range_y: float = 48.0
@export_range(0.0, 1.0, 0.01) var dodge_chance: float = 0.01  # 1% base monster dodge chance

var synced_anim: String = "idle":
	set(value):
		if synced_anim == value:
			return
		synced_anim = value
		if is_node_ready():
			_apply_animation()

@onready var ledge_check: RayCast2D = $LedgeCheck
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")
var _idle_timer: float = 0.0
var _patrol_timer: float = 2.0
var _aggro_target: Node2D = null
var _aggro_timer: float = 0.0
var _knockback_timer: float = 0.0
var _is_hurt_anim: bool = false


func _ready() -> void:
	add_to_group("enemies")
	floor_snap_length = 12.0
	floor_constant_speed = true
	floor_stop_on_slope = true
	current_hp = max_hp
	if sprite:
		sprite.animation_finished.connect(_on_sprite_animation_finished)
		sprite.flip_h = facing_dir < 0
		_apply_animation()
	
	# Only the dedicated server runs ant AI and physics
	if not multiplayer.is_server():
		set_physics_process(false)
		return
	
	facing_dir = -1 if randf() < 0.5 else 1
	_update_ledge_ray()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta
	
	# Handle knockback stun before normal AI
	if _knockback_timer > 0.0:
		_knockback_timer -= delta
		# Keep the ant from getting knocked off platform edges (MapleStory-style)
		if is_on_floor() and velocity.x != 0.0:
			var slide_dir: int = 1 if velocity.x > 0.0 else -1
			ledge_check.position.x = 26.0 * slide_dir
			ledge_check.force_raycast_update()
			if not ledge_check.is_colliding():
				velocity.x = 0.0
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		move_and_slide()
		_check_player_contact()
		_update_server_animation()
		return
	
	if is_instance_valid(_aggro_target) and _aggro_timer > 0.0:
		_aggro_timer -= delta
		_process_chase()
		if _aggro_timer <= 0.0:
			_aggro_target = null
	else:
		_aggro_target = null
		_process_patrol(delta)
	
	move_and_slide()
	_check_player_contact()
	_update_server_animation()


func _process_patrol(delta: float) -> void:
	if _idle_timer > 0.0:
		_idle_timer -= delta
		velocity.x = 0.0
		return
	
	_patrol_timer -= delta
	if _patrol_timer <= 0.0:
		_idle_timer = randf_range(0.6, 1.8)
		_patrol_timer = randf_range(2.0, 4.5)
		if randf() < 0.5:
			_flip_direction()
		return
	
	if is_on_floor() and (is_on_wall() or not ledge_check.is_colliding()):
		_flip_direction()
	
	velocity.x = facing_dir * move_speed


func _process_chase() -> void:
	var dx: float = _aggro_target.global_position.x - global_position.x
	
	if absf(dx) <= 12.0:
		velocity.x = 0.0
		return
	
	var desired_dir: int = 1 if dx > 0.0 else -1
	if desired_dir != facing_dir:
		facing_dir = desired_dir
		_update_ledge_ray()
		ledge_check.force_raycast_update()
	
	if is_on_floor() and not ledge_check.is_colliding():
		velocity.x = 0.0
		return
	
	velocity.x = facing_dir * move_speed


func _check_player_contact() -> void:
	for player in get_tree().get_nodes_in_group("players"):
		if not player is Node2D:
			continue
		var diff: Vector2 = player.global_position - global_position
		if absf(diff.x) <= contact_range_x and absf(diff.y) <= contact_range_y:
			if player.has_method("take_contact_damage"):
				player.take_contact_damage(contact_damage, global_position)


func _flip_direction() -> void:
	facing_dir *= -1
	_update_ledge_ray()


func _update_ledge_ray() -> void:
	ledge_check.position.x = 26.0 * facing_dir


func _update_server_animation() -> void:
	if _knockback_timer > 0.0 or _is_hurt_anim:
		synced_anim = "hurt"
	elif absf(velocity.x) > 5.0:
		synced_anim = "chase" if is_instance_valid(_aggro_target) else "walk"
	else:
		synced_anim = "idle"


func _apply_animation() -> void:
	if not sprite or not sprite.sprite_frames:
		return
	var anim_name := StringName(synced_anim)
	if not sprite.sprite_frames.has_animation(anim_name):
		return
	if sprite.animation != anim_name:
		sprite.play(anim_name)
	elif not sprite.is_playing() and sprite.sprite_frames.get_animation_loop(anim_name):
		sprite.play(anim_name)


func _on_sprite_animation_finished() -> void:
	if sprite and sprite.animation == &"hurt":
		_is_hurt_anim = false
		if multiplayer.is_server():
			_update_server_animation()
		else:
			_apply_animation()


func take_damage(amount: int, is_crit: bool = false, attacker: Node = null) -> void:
	if not multiplayer.is_server():
		return

	# Monster 1% Dodge check (0 damage, no knockback, floating MISS!)
	if randf() < dodge_chance:
		_show_dodge_effect.rpc()
		if is_instance_valid(attacker) and attacker is Node2D:
			_aggro_target = attacker
			_aggro_timer = aggro_duration
			_idle_timer = 0.0
		return
	
	current_hp = maxi(0, current_hp - amount)
	_show_damage_effect.rpc(amount, is_crit, current_hp <= 0)
	
	if is_instance_valid(attacker) and attacker is Node2D:
		_aggro_target = attacker
		_aggro_timer = aggro_duration
		_idle_timer = 0.0
		
		# Apply knockback only if the hit meets the damage threshold
		var kb_threshold: int = int(ceil(max_hp * knockback_threshold_pct))
		if amount >= kb_threshold:
			var push_dir: float = 1.0 if global_position.x >= attacker.global_position.x else -1.0
			velocity.x = push_dir * knockback_speed
			_knockback_timer = knockback_duration
	
	if current_hp <= 0:
		if is_instance_valid(attacker):
			if attacker.has_method("grant_exp"):
				attacker.grant_exp(exp_reward)
			if attacker.has_method("notify_enemy_defeated"):
				attacker.notify_enemy_defeated("ant")
		_drop_loot()
		queue_free()


func _drop_loot() -> void:
	var wm := get_tree().current_scene
	if not wm or not wm.has_method("spawn_loot_drop"):
		return
	var dropped_any: bool = false
	var table: Array = [
		["res://resources/items/jellopy.tres", 0.72],
		["res://resources/items/sticky_mucus.tres", 0.48],
		["res://resources/items/ant_jaw.tres", 0.44],
		["res://resources/items/chitin_shell.tres", 0.20],
	]
	for entry in table:
		if randf() < float(entry[1]):
			wm.spawn_loot_drop(global_position, str(entry[0]), 1)
			dropped_any = true
	if not dropped_any:
		wm.spawn_loot_drop(global_position, "res://resources/items/jellopy.tres", 1)


@rpc("authority", "call_local", "reliable")
func _show_dodge_effect() -> void:
	SoundManager.play("dodge_miss", -3.0, 0.06)
	var label := Label.new()
	label.text = "MISS!"
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_color_override("font_color", Color(0.85, 0.94, 1.0))
	label.z_index = 100

	get_tree().current_scene.add_child(label)
	label.global_position = global_position + Vector2(-20.0, -36.0)

	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "global_position:y", label.global_position.y - 36.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.25).set_delay(0.3)
	tween.chain().tween_callback(label.queue_free)


@rpc("authority", "call_local", "reliable")
func _show_damage_effect(amount: int, is_crit: bool, was_killed: bool = false) -> void:
	_spawn_damage_number(amount, is_crit)
	SoundManager.play("crit" if is_crit else "hit", -1.0, 0.06)
	if was_killed:
		SoundManager.play("mob_defeat", -1.0, 0.05)
	
	if sprite:
		_is_hurt_anim = true
		if sprite.sprite_frames and sprite.sprite_frames.has_animation(&"hurt"):
			sprite.stop()
			sprite.play(&"hurt")
		sprite.modulate = Color(2.4, 2.4, 2.4, 1.0)
		var tween := create_tween()
		tween.tween_property(sprite, "modulate", Color.WHITE, 0.14)


func _spawn_damage_number(amount: int, is_crit: bool) -> void:
	var label := Label.new()
	label.text = "%d!" % amount if is_crit else str(amount)
	label.add_theme_font_size_override("font_size", 26 if is_crit else 20)
	label.add_theme_constant_override("outline_size", 5)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2) if is_crit else Color(1.0, 0.45, 0.15))
	label.z_index = 100

	get_tree().current_scene.add_child(label)
	label.global_position = global_position + Vector2(randf_range(-14.0, 14.0), -34.0)

	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "global_position:y", label.global_position.y - 42.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.25).set_delay(0.3)
	tween.chain().tween_callback(label.queue_free)
