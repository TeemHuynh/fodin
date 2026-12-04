extends CharacterBody2D

signal stats_changed

@export_group("MapleStory Physics")
@export var move_speed: float = 200.0          # Base 100% walk speed
@export var ground_accel: float = 2000.0       # Snappy start
@export var ground_friction: float = 1950.0    # Slight grounded stop
@export var jump_velocity: float = -580.0      # Crisp jump impulse
@export var rise_gravity: float = 1950.0       # Gravity while moving upward
@export var fall_gravity: float = 2350.0       # Heavier fall kills floatiness
@export var max_fall_speed: float = 670.0      # Classic MS terminal velocity
@export var allow_variable_jump: bool = false  # False = Classic MS fixed arc; True = Short-hop on release
@export var jump_cut_multiplier: float = 0.5
@export var air_accel: float = 120.0           # Tiny mid-air drift (0 = fully locked)
@export var air_brake: float = 600.0           # Counter-steering against jump momentum
@export var air_drag: float = 0.0              # Passive air slowdown when no direction is held
@export var climb_speed: float = 160.0

@export_group("Game Feel Timers")
@export var coyote_time: float = 0.08            # Grace period after walking off a ledge
@export var jump_buffer_time: float = 0.10       # Queues jump if pressed right before landing
@export var ladder_regrab_cooldown: float = 0.22 # Prevents snapping back onto a ladder while holding Up

@export_group("Combat")
@export var attack_cooldown_ms: int = 450
@export var attack_range_x: float = 85.0
@export var attack_range_y: float = 55.0
@export var min_damage: int = 8
@export var max_damage: int = 14
@export var crit_chance: float = 0.2

@export_group("Defense")
@export var iframe_duration_ms: int = 1200
@export var knockback_velocity: Vector2 = Vector2(260.0, -240.0)
@export var knockback_lock_time: float = 0.22

# Server-authoritative stats
var level: int = 1
var max_hp: int = 100
var current_hp: int = 100
var current_exp: int = 0
var exp_to_next: int = 45

@onready var camera: Camera2D = $Camera2D
@onready var sprite: Sprite2D = $Sprite2D

var _overlapping_ladders: Array[Area2D] = []
var _current_ladder: Area2D = null
var _is_climbing: bool = false
var _last_attack_ms: int = 0
var _last_damaged_ms: int = 0
var _knockback_timer: float = 0.0
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _ladder_regrab_timer: float = 0.0


func _enter_tree() -> void:
	if name.is_valid_int():
		set_multiplayer_authority(name.to_int())


func _ready() -> void:
	add_to_group("players")
	camera.enabled = is_multiplayer_authority()
	if is_multiplayer_authority():
		camera.make_current()
	else:
		set_physics_process(false)


func set_ladder_overlap(ladder: Area2D, is_entering: bool) -> void:
	if not is_multiplayer_authority():
		return

	if is_entering:
		if not _overlapping_ladders.has(ladder):
			_overlapping_ladders.append(ladder)
	else:
		_overlapping_ladders.erase(ladder)
		if ladder == _current_ladder:
			_stop_climbing()


func _physics_process(delta: float) -> void:
	if _knockback_timer > 0.0:
		_knockback_timer -= delta
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0
		if not is_on_floor():
			var kb_grav: float = rise_gravity if velocity.y < 0.0 else fall_gravity
			velocity.y = minf(velocity.y + kb_grav * delta, max_fall_speed)
		velocity.x = move_toward(velocity.x, 0.0, 450.0 * delta)
		move_and_slide()
		return

	if _is_climbing:
		_process_climbing()
	else:
		_process_normal_movement(delta)

	if not _is_climbing and Input.is_action_pressed("attack"):
		var now: int = Time.get_ticks_msec()
		if now - _last_attack_ms >= attack_cooldown_ms:
			_last_attack_ms = now
			request_attack.rpc_id(1)

	move_and_slide()


func _process_normal_movement(delta: float) -> void:
	# 1. Update coyote time, jump buffer, and ladder re-grab timers
	if is_on_floor():
		_coyote_timer = coyote_time
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)

	if Input.is_action_pressed("jump"):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)

	if _ladder_regrab_timer > 0.0:
		_ladder_regrab_timer = maxf(_ladder_regrab_timer - delta, 0.0)

	# 2. Asymmetric MapleStory gravity with terminal velocity
	if not is_on_floor():
		var current_gravity: float = rise_gravity if velocity.y < 0.0 else fall_gravity
		velocity.y = minf(velocity.y + current_gravity * delta, max_fall_speed)

	# 3. Grab a ladder if overlapping, off cooldown, and pressing Up or Down
	if _ladder_regrab_timer <= 0.0 and not _overlapping_ladders.is_empty():
		var vertical_input: float = Input.get_axis("move_up", "move_down")
		if vertical_input != 0.0:
			if vertical_input > 0.0 and is_on_floor():
				position.y += 2.0
			_start_climbing(_overlapping_ladders.back())
			return

	# 4. Horizontal movement: snappy on ground, momentum-locked with counter-steering in the air
	var direction: float = Input.get_axis("move_left", "move_right")
	if is_on_floor():
		if direction != 0.0:
			velocity.x = move_toward(velocity.x, direction * move_speed, ground_accel * delta)
			sprite.flip_h = direction < 0.0
		else:
			velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
	else:
		if direction != 0.0:
			var is_braking: bool = velocity.x != 0.0 and signf(direction) != signf(velocity.x)
			if is_braking:
				# Brake strongly toward 0 without doing a full-speed mid-air U-turn
				velocity.x = move_toward(velocity.x, 0.0, air_brake * delta)
			else:
				velocity.x = move_toward(velocity.x, direction * move_speed, air_accel * delta)
		elif air_drag > 0.0:
			velocity.x = move_toward(velocity.x, 0.0, air_drag * delta)

	# 5. Drop through one-way platforms (Down + Jump) or execute buffered/coyote jump
	if is_on_floor() and Input.is_action_pressed("move_down") and Input.is_action_just_pressed("jump"):
		position.y += 2.0
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0
	elif not Input.is_action_pressed("move_down") and _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = jump_velocity
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0

	# 6. Optional variable jump height (short-hop when releasing Jump early)
	if allow_variable_jump and Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= jump_cut_multiplier


func _process_climbing() -> void:
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0

	var vertical_input: float = Input.get_axis("move_up", "move_down")
	velocity.x = 0.0
	velocity.y = vertical_input * climb_speed

	var horizontal_input: float = Input.get_axis("move_left", "move_right")
	if Input.is_action_pressed("jump") and horizontal_input != 0.0:
		_stop_climbing()
		_ladder_regrab_timer = ladder_regrab_cooldown
		velocity.x = horizontal_input * move_speed
		velocity.y = jump_velocity * 0.85
		sprite.flip_h = horizontal_input < 0.0
		return

	if is_on_floor() and vertical_input > 0.0:
		_stop_climbing()


func _start_climbing(ladder: Area2D) -> void:
	_is_climbing = true
	_current_ladder = ladder
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	velocity = Vector2.ZERO
	global_position.x = ladder.global_position.x


func _stop_climbing() -> void:
	_is_climbing = false
	_current_ladder = null


# --- SERVER-AUTHORITATIVE COMBAT, DAMAGE & LEVELING ---

@rpc("any_peer", "reliable")
func request_attack() -> void:
	if not multiplayer.is_server():
		return

	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return

	var now: int = Time.get_ticks_msec()
	if now - _last_attack_ms < attack_cooldown_ms - 50:
		return
	_last_attack_ms = now

	var facing: float = -1.0 if sprite.flip_h else 1.0
	_play_attack_effect.rpc(facing)

	# Basic attack: find only the single closest valid enemy in front of the player
	var closest_enemy: Node2D = null
	var closest_dist_sq: float = INF

	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not enemy is Node2D:
			continue
		var diff: Vector2 = enemy.global_position - global_position
		var in_front: bool = (diff.x * facing) >= -15.0 and absf(diff.x) <= attack_range_x
		var in_height: bool = absf(diff.y) <= attack_range_y

		if in_front and in_height and enemy.has_method("take_damage"):
			var dist_sq: float = diff.length_squared()
			if dist_sq < closest_dist_sq:
				closest_dist_sq = dist_sq
				closest_enemy = enemy

	if closest_enemy:
		var is_crit: bool = randf() < crit_chance
		var dmg: int = randi_range(min_damage, max_damage)
		if is_crit:
			dmg = int(round(dmg * 1.6))
		closest_enemy.take_damage(dmg, is_crit, self)


func take_contact_damage(amount: int, from_pos: Vector2) -> void:
	if not multiplayer.is_server():
		return

	# Server-side i-frame check
	var now: int = Time.get_ticks_msec()
	if now - _last_damaged_ms < iframe_duration_ms:
		return
	_last_damaged_ms = now

	current_hp = maxi(0, current_hp - amount)
	var knock_dir: float = -1.0 if global_position.x < from_pos.x else 1.0

	if current_hp <= 0:
		# Simple respawn on death
		current_hp = max_hp
		_sync_stats.rpc(level, current_hp, max_hp, current_exp, exp_to_next)
		_respawn_client.rpc_id(get_multiplayer_authority(), Vector2(0.0, 100.0))
		return

	_sync_stats.rpc(level, current_hp, max_hp, current_exp, exp_to_next)
	_on_damaged_effect.rpc(amount, knock_dir)


@rpc("any_peer", "call_local", "reliable")
func _on_damaged_effect(amount: int, knock_dir: float) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return

	# Apply knockback only on the owning client
	if is_multiplayer_authority():
		_stop_climbing()
		_knockback_timer = knockback_lock_time
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0
		velocity = Vector2(knock_dir * knockback_velocity.x, knockback_velocity.y)

	_spawn_player_damage_number(amount)
	_play_iframe_blink()


@rpc("any_peer", "call_local", "reliable")
func _respawn_client(spawn_pos: Vector2) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	if is_multiplayer_authority():
		_stop_climbing()
		_knockback_timer = 0.0
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0
		_ladder_regrab_timer = 0.0
		velocity = Vector2.ZERO
		global_position = spawn_pos


func _play_iframe_blink() -> void:
	if not sprite:
		return
	var blink_count: int = 6
	var step_time: float = (iframe_duration_ms / 1000.0) / float(blink_count * 2)
	var tween := create_tween()
	for i in range(blink_count):
		tween.tween_property(sprite, "modulate:a", 0.35, step_time)
		tween.tween_property(sprite, "modulate:a", 1.0, step_time)


func _spawn_player_damage_number(amount: int) -> void:
	var label := Label.new()
	label.text = str(amount)
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_constant_override("outline_size", 5)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_color_override("font_color", Color(0.95, 0.2, 0.85))  # Classic MapleStory magenta/red player hit
	label.z_index = 110

	get_tree().current_scene.add_child(label)
	label.global_position = global_position + Vector2(-12.0, -52.0)

	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "global_position:y", label.global_position.y - 38.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.25).set_delay(0.3)
	tween.chain().tween_callback(label.queue_free)


func grant_exp(amount: int) -> void:
	if not multiplayer.is_server():
		return

	current_exp += amount
	var leveled_up: bool = false

	while current_exp >= exp_to_next:
		current_exp -= exp_to_next
		level += 1
		exp_to_next = int(round(exp_to_next * 1.45))
		max_hp += 25
		current_hp = max_hp
		min_damage += 2
		max_damage += 3
		leveled_up = true

	_sync_stats.rpc(level, current_hp, max_hp, current_exp, exp_to_next)
	if leveled_up:
		_show_level_up_effect.rpc()


@rpc("any_peer", "call_local", "reliable")
func _sync_stats(new_lvl: int, new_hp: int, new_max_hp: int, new_exp: int, new_exp_next: int) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return

	level = new_lvl
	current_hp = new_hp
	max_hp = new_max_hp
	current_exp = new_exp
	exp_to_next = new_exp_next
	stats_changed.emit()


@rpc("any_peer", "call_local", "reliable")
func _show_level_up_effect() -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return

	var label := Label.new()
	label.text = "LEVEL UP! (Lv.%d)" % level
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.25))
	label.z_index = 120
	get_tree().current_scene.add_child(label)
	label.global_position = global_position + Vector2(-70.0, -75.0)

	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "global_position:y", label.global_position.y - 55.0, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.4).set_delay(0.7)
	tween.chain().tween_callback(label.queue_free)


@rpc("any_peer", "call_local", "reliable")
func _play_attack_effect(facing: float) -> void:
	var slash := ColorRect.new()
	slash.size = Vector2(56, 20)
	slash.color = Color(1.0, 1.0, 0.85, 0.8)
	slash.position = Vector2(20, -10) if facing > 0.0 else Vector2(-76, -10)
	add_child(slash)

	var tween := slash.create_tween()
	tween.tween_property(slash, "modulate:a", 0.0, 0.14)
	tween.tween_callback(slash.queue_free)
