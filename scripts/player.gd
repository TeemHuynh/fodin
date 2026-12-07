extends CharacterBody2D

signal stats_changed
signal weapon_changed(weapon: WeaponData)
signal shield_changed(shield: ShieldData)
signal inventory_changed

const PROJECTILE_SCRIPT = preload("res://scripts/projectile.gd")
const FX_SWING_ARC = preload("res://sprites/effects/fx_swing_arc.png")
const FX_STAB_STREAK = preload("res://sprites/effects/fx_stab_streak.png")
const HELD_BOW_DRAWN = preload("res://sprites/weapons/held_bow_drawn.png")
const PROJ_ARROW_TEX = preload("res://sprites/weapons/proj_arrow.png")
const PROJ_BOLT_TEX = preload("res://sprites/weapons/proj_bolt.png")

const BASE_ATTACK_COOLDOWN_MS: float = 643.0  # Matches 8-frame attack animation at 12.6 FPS
const BARE_FISTS_PATH: String = "res://resources/weapons/bare_fists.tres"
const INVENTORY_SIZE: int = 28

const STARTER_ITEM_LOADOUT: Array = [
	["res://resources/weapons/starter_dagger.tres", 1],
	["res://resources/weapons/one_handed_sword.tres", 1],
	["res://resources/weapons/one_handed_axe.tres", 1],
	["res://resources/weapons/one_handed_mace.tres", 1],
	["res://resources/weapons/one_handed_spear.tres", 1],
	["res://resources/weapons/two_handed_sword.tres", 1],
	["res://resources/weapons/two_handed_axe.tres", 1],
	["res://resources/weapons/two_handed_mace.tres", 1],
	["res://resources/weapons/spear.tres", 1],
	["res://resources/weapons/polearm.tres", 1],
	["res://resources/weapons/wand.tres", 1],
	["res://resources/weapons/staff.tres", 1],
	["res://resources/shields/wooden_shield.tres", 1],
	["res://resources/weapons/bow.tres", 1],
	["res://resources/weapons/crossbow.tres", 1],
	["res://resources/weapons/heavy_crossbow.tres", 1],
	["res://resources/weapons/claw.tres", 1],
	["res://resources/ammo/arrow.tres", 200],
	["res://resources/ammo/crossbow_bolt.tres", 200],
	["res://resources/ammo/throwing_star.tres", 200],
	["res://resources/ammo/throwing_knife.tres", 200],
]

# Exact near-hand anchor per animation frame (x, y relative to 48x48 sprite center, rotation_deg facing right)
const HAND_ANCHORS: Dictionary = {
	&"idle": [
		Vector3(-6.2, 10.0, 22.0), Vector3(-6.2, 10.0, 22.0),
		Vector3(-6.6,  8.3, 18.0), Vector3(-6.7,  8.0, 16.0),
		Vector3(-6.6,  8.3, 18.0), Vector3(-6.2, 10.0, 22.0),
		Vector3(-6.2, 10.0, 22.0), Vector3(-6.2, 10.0, 22.0),
	],
	&"walk": [
		Vector3(-9.3,  9.5,  40.0), Vector3(-10.3, 9.8,  46.0),
		Vector3(-6.0, 10.5,  24.0), Vector3(  0.5, 8.5,  -8.0),
		Vector3( 2.5,  8.5, -18.0), Vector3(  3.3, 8.8, -24.0),
		Vector3(-1.3, 10.5,   4.0), Vector3( -7.0, 9.0,  28.0),
	],
	&"jump": [
		Vector3(-10.0, 10.0, 42.0), Vector3(-10.0, 5.0, 32.0),
		Vector3(-10.5,  5.5, 32.0), Vector3(-10.5, 3.5, 22.0),
	],
	&"fall": [
		Vector3(-10.0,  0.0, -25.0), Vector3(-10.0, -1.5, -45.0),
	],
	&"land": [
		Vector3(-10.5,  9.5, 36.0), Vector3( -8.5, 10.5, 28.0),
	],
	# Overhead-to-low melee weapon swing (matches Row 8 attack_swing frames 0..7)
	&"attack_swing": [
		Vector3(-8.5, -2.5, -115.0), Vector3(-10.5, -4.0, -135.0),
		Vector3( 7.5,  0.5,  -16.0), Vector3(  9.5,  6.5,   28.0),
		Vector3( 7.5,  9.0,   48.0), Vector3(  3.0,  4.0,  -22.0),
		Vector3(-3.5,  9.0,   10.0), Vector3( -6.0, 10.0,   18.0),
	],
	# Straight thrust / shoot / throw (matches Row 4 attack frames 0..7)
	&"attack": [
		Vector3(-6.0,  6.5,  10.0), Vector3(-9.0,  6.5,  12.0),
		Vector3( 9.5,  3.0,   0.0), Vector3(12.5,  3.0,   0.0),
		Vector3(11.2,  3.0,   0.0), Vector3( 4.5,  4.5,  -6.0),
		Vector3(-2.5,  8.5,  12.0), Vector3(-6.0, 10.0,  18.0),
	],
	# Bow nock -> draw -> aim -> release (matches Row 9 attack_bow frames 0..7)
	&"attack_bow": [
		Vector3( 9.5, 4.0,  6.0), Vector3(11.0, 3.0,  0.0),
		Vector3(11.0, 3.0,  0.0), Vector3(10.5, 3.0,  0.0),
		Vector3(10.5, 3.0,  0.0), Vector3(11.0, 3.0, -3.0),
		Vector3( 7.5, 7.0, 18.0), Vector3( 3.5, 10.5, 38.0),
	],
	# Light Crossbow load -> lock -> aim -> fire + recoil (matches Row 10 attack_crossbow frames 0..7)
	&"attack_crossbow": [
		Vector3(5.5, 5.5, 14.0), Vector3(6.0, 5.0, 10.0),
		Vector3(6.0, 5.0,  6.0), Vector3(7.0, 4.0,  0.0),
		Vector3(7.0, 4.0,  0.0), Vector3(4.5, 3.5, -8.0),
		Vector3(5.5, 5.0, -2.0), Vector3(5.5, 6.0,  4.0),
	],
	# Professional 2H martial cleave (German Longsword Vom Tag / Battle Axe / War Hammer / Halberd / Staff)
	&"attack_2h_swing": [
		Vector3( -9.0, -4.0, -142.0), Vector3(-12.5, -6.0, -162.0),
		Vector3(  5.5, -0.5,  -45.0), Vector3( 10.0,  6.5,   18.0),
		Vector3(  7.5, 11.0,   52.0), Vector3(  4.0,  8.5,   28.0),
		Vector3( -2.0,  9.0,   38.0), Vector3( -2.5,  3.0,   50.0),
	],
	# Professional fencing / spear / longsword thrust (chamber -> explosive horizontal lunge -> withdraw)
	&"attack_thrust": [
		Vector3( -9.5, 6.0, -4.0), Vector3(-12.5, 5.5, -2.0),
		Vector3( 10.5, 4.5,  0.0), Vector3( 14.5, 4.5,  0.0),
		Vector3( 13.5, 4.5,  0.0), Vector3(  3.5, 5.5, -2.0),
		Vector3( -3.5, 8.0, 12.0), Vector3( -5.5, 9.5, 20.0),
	],
	# Shinobi / MapleStory Assassin throwing-star & knife whip-flick (Row 13)
	&"attack_claw_throw": [
		Vector3( -8.5,  0.0, -110.0), Vector3(-10.5, -1.5, -130.0),
		Vector3(  9.5,  1.5,  -15.0), Vector3( 10.5,  6.0,   25.0),
		Vector3(  5.5,  9.0,   42.0), Vector3(  1.0,  6.5,   10.0),
		Vector3( -4.5,  8.5,   20.0), Vector3( -6.0, 10.0,   22.0),
	],
	# Climbing right-hand rung anchors (used so Claw stays mounted right on the climbing hand!)
	&"climb": [
		Vector3(10.3, -10.0, -78.0), Vector3(9.8, -8.5, -72.0),
		Vector3( 9.2,  -4.5, -62.0), Vector3(8.5, -1.5, -52.0),
		Vector3( 8.5,  -2.5, -52.0), Vector3(9.2, -5.5, -62.0),
		Vector3( 9.8,  -7.5, -72.0), Vector3(10.3, -8.5, -78.0),
	],
	# Prone & Prone Attack near-fist anchors (used so Claw stays on the hand while prone/jabbing!)
	&"prone": [
		Vector3(8.0, 20.0, 0.0), Vector3(8.0, 20.0, 0.0),
		Vector3(8.0, 19.5, 0.0), Vector3(8.0, 20.0, 0.0),
	],
	&"prone_attack": [
		Vector3(-6.0, 19.0, 0.0), Vector3(14.0, 19.0, 0.0),
		Vector3(16.0, 19.0, 0.0), Vector3(16.0, 19.0, 0.0),
		Vector3(11.0, 19.0, 0.0), Vector3( 8.0, 20.0, 0.0),
	],
}

# Heavy Crossbow frame anchors during attack_crossbow (raises from low-ready -> loads -> aims -> fires -> lowers)
const HEAVY_CROSSBOW_ATTACK_ANCHORS: Array = [
	Vector3(4.0, 7.0, 18.0), Vector3(7.0, 5.0,  8.0),
	Vector3(7.0, 5.0,  4.0), Vector3(8.0, 4.0,  0.0),
	Vector3(8.0, 4.0,  0.0), Vector3(5.5, 3.5, -9.0),
	Vector3(4.0, 6.5, 10.0), Vector3(0.5, 8.5, 26.0),
]

# Shield anchors: strapped on the player's back when idle/moving (z=-2), brought forward when attacking/blocking (z=-1)
const SHIELD_ANCHOR_BACK := Vector2(-5.5, 4.5)
const SHIELD_ANCHOR_GUARD := Vector2(6.5, 6.0)

@export_group("MapleStory Physics")
@export var move_speed: float = 200.0
@export var ground_accel: float = 2000.0
@export var ground_friction: float = 1950.0
@export var jump_velocity: float = -580.0
@export var rise_gravity: float = 1950.0
@export var fall_gravity: float = 2350.0
@export var max_fall_speed: float = 670.0
@export var allow_variable_jump: bool = false
@export var jump_cut_multiplier: float = 0.5
@export var air_accel: float = 120.0
@export var air_brake: float = 600.0
@export var air_drag: float = 0.0
@export var climb_speed: float = 160.0

@export_group("Game Feel Timers")
@export var coyote_time: float = 0.08
@export var jump_buffer_time: float = 0.10
@export var ladder_regrab_cooldown: float = 0.22

@export_group("Combat")
@export var equipped_weapon: WeaponData = null:
	set(value):
		equipped_weapon = value
		if is_node_ready():
			_on_weapon_updated()
@export var equipped_shield: ShieldData = null:
	set(value):
		equipped_shield = value
		if is_node_ready():
			_on_shield_updated()
@export var attack_cooldown_ms: int = 1286
@export var attack_box_size: Vector2 = Vector2(22.0, 8.0)
@export var attack_box_offset: Vector2 = Vector2(18.0, -3.0)
@export var min_damage: int = 1
@export var max_damage: int = 1
@export var crit_chance: float = 0.1

@export_group("Defense")
@export var iframe_duration_ms: int = 1200
@export var knockback_velocity: Vector2 = Vector2(260.0, -240.0)
@export var knockback_lock_time: float = 0.22
@export_range(0.0, 1.0, 0.01) var dodge_chance: float = 0.01  # 1% base dodge chance

# Server-authoritative stats & allocatable attributes
const BASE_ATTRIBUTE_VALUE: int = 4
var level: int = 1
var max_hp: int = 100
var current_hp: int = 100
var current_exp: int = 0
var exp_to_next: int = 45
var stat_points: int = 5
var stat_str: int = BASE_ATTRIBUTE_VALUE
var stat_dex: int = BASE_ATTRIBUTE_VALUE
var stat_int: int = BASE_ATTRIBUTE_VALUE
var stat_luk: int = BASE_ATTRIBUTE_VALUE
var stat_agi: int = BASE_ATTRIBUTE_VALUE
var stat_vit: int = BASE_ATTRIBUTE_VALUE
var _level_min_damage_bonus: int = 0
var _level_max_damage_bonus: int = 0
var _default_weapon: WeaponData = null

# Inventory: Array of null OR { "item": Resource, "count": int }
var inventory: Array = []

# Synced animation state (replicated via MultiplayerSynchronizer)
var synced_anim: String = "idle":
	set(value):
		if synced_anim == value:
			return
		synced_anim = value
		if is_node_ready() and not is_multiplayer_authority():
			_apply_synced_animation()

var synced_anim_paused: bool = false:
	set(value):
		if synced_anim_paused == value:
			return
		synced_anim_paused = value
		if is_node_ready() and not is_multiplayer_authority():
			_apply_synced_animation()

@onready var camera: Camera2D = $Camera2D
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var held_weapon: Sprite2D = $AnimatedSprite2D/HeldWeapon
@onready var held_shield: Sprite2D = $AnimatedSprite2D/HeldShield
@onready var nocked_ammo: Sprite2D = $AnimatedSprite2D/NockedAmmo
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var _overlapping_ladders: Array[Area2D] = []
var _current_ladder: Area2D = null
var _is_climbing: bool = false
var _is_prone: bool = false
var _is_attacking: bool = false
var _is_prone_attacking: bool = false
var _is_landing: bool = false
var _was_on_floor: bool = true
var _last_attack_ms: int = 0
var _last_damaged_ms: int = 0
var _last_ammo_warn_ms: int = 0
var _shield_guard_until_ms: int = 0
var _ranged_shot_token: int = 0
var _knockback_timer: float = 0.0
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _ladder_regrab_timer: float = 0.0


func _enter_tree() -> void:
	if name.is_valid_int():
		set_multiplayer_authority(name.to_int())


func _ready() -> void:
	add_to_group("players")
	_init_starter_inventory()
	_on_weapon_updated()
	_on_shield_updated()
	sprite.animation_finished.connect(_on_sprite_animation_finished)
	sprite.frame_changed.connect(_update_held_gear)
	sprite.animation_changed.connect(_update_held_gear)
	camera.enabled = is_multiplayer_authority()
	if is_multiplayer_authority():
		camera.make_current()
		_set_animation(&"idle", false)
	else:
		set_physics_process(false)
		_apply_synced_animation()
	_update_held_gear()


func _process(_delta: float) -> void:
	_update_held_gear()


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
		_is_prone = false
		_is_attacking = false
		_is_prone_attacking = false
		_is_landing = false
		if not is_on_floor():
			var kb_grav: float = rise_gravity if velocity.y < 0.0 else fall_gravity
			velocity.y = minf(velocity.y + kb_grav * delta, max_fall_speed)
		velocity.x = move_toward(velocity.x, 0.0, 450.0 * delta)
		move_and_slide()
		_update_animation()
		return

	if _is_climbing:
		_is_prone = false
		_process_climbing()
	else:
		_process_normal_movement(delta)

	if not _is_climbing and not _is_attacking and Input.is_action_pressed("attack"):
		var now: int = Time.get_ticks_msec()
		if _is_prone:
			# Prone attack is ALWAYS barefisted and uses Bare Fists cooldown & stats!
			var prone_cd: int = _get_bare_fists().get_effective_cooldown_ms()
			if now - _last_attack_ms >= prone_cd:
				_last_attack_ms = now
				_start_prone_attack_animation()
				request_attack.rpc_id(1, true, "prone")
		else:
			var weapon: WeaponData = _get_active_weapon()
			# Bows & Crossbows cannot attack while jumping/airborne (must be grounded like MapleStory!)
			if not is_on_floor() and not weapon.can_attack_in_air:
				pass
			elif now - _last_attack_ms >= get_attack_cooldown_ms():
				_last_attack_ms = now
				if weapon.is_ranged:
					var facing: float = -1.0 if sprite.flip_h else 1.0
					var out_of_ammo: bool = weapon.ammo_type != "" and get_ammo_count(weapon.ammo_type) <= 0
					var point_blank: bool = _has_point_blank_enemy(weapon, facing)
					if out_of_ammo or point_blank:
						# Swing the Bow / Crossbow / Claw in melee (99% weaker than ammo attack!)
						if out_of_ammo and now - _last_ammo_warn_ms >= 1200:
							_last_ammo_warn_ms = now
							_spawn_floating_notice("Out of %s!" % _ammo_label(weapon.ammo_type), Color(1.0, 0.55, 0.35))
						_start_ranged_melee_animation()
						request_attack.rpc_id(1, false, "whack")
					else:
						if weapon.ammo_type != "" and not multiplayer.is_server():
							consume_ammo(weapon.ammo_type)
						_start_attack_animation(weapon.attack_animation)
						request_attack.rpc_id(1, false, "ranged")
				elif weapon.has_swing_and_stab:
					# Randomly choose Swing or Stab on every melee attack (classic MapleStory!)
					var is_swing: bool = randf() < weapon.swing_weight
					var variant: String = "swing" if is_swing else "stab"
					var anim_to_play: StringName = weapon.swing_animation if is_swing else weapon.stab_animation
					_start_attack_animation(anim_to_play)
					request_attack.rpc_id(1, false, variant)
				else:
					_start_attack_animation(weapon.attack_animation)
					request_attack.rpc_id(1, false, "punch")

	move_and_slide()
	_update_animation()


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

	# 2b. Lock all player movement, turning, jumping, and ladder grabs until attack animation completes!
	if _is_attacking:
		_jump_buffer_timer = 0.0
		if is_on_floor():
			velocity.x = 0.0
		return

	# 3. Grab a ladder if overlapping, off cooldown, and pressing Up or Down
	if _ladder_regrab_timer <= 0.0 and not _overlapping_ladders.is_empty():
		var vertical_input: float = Input.get_axis("move_up", "move_down")
		if vertical_input != 0.0:
			if vertical_input > 0.0 and is_on_floor():
				position.y += 2.0
			_is_prone = false
			_start_climbing(_overlapping_ladders.back())
			return

	# 4. MapleStory Prone: holding Down while grounded (and not climbing a ladder)
	var holding_down: bool = Input.is_action_pressed("move_down")
	_is_prone = is_on_floor() and holding_down

	# 5. Horizontal movement: locked to smooth stop while prone, snappy on ground, momentum-locked in air
	var direction: float = Input.get_axis("move_left", "move_right")
	if is_on_floor():
		if _is_prone:
			velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
			if direction != 0.0 and not _is_prone_attacking:
				sprite.flip_h = direction < 0.0
		elif direction != 0.0:
			velocity.x = move_toward(velocity.x, direction * move_speed, ground_accel * delta)
			sprite.flip_h = direction < 0.0
		else:
			velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
	else:
		if direction != 0.0:
			var is_braking: bool = velocity.x != 0.0 and signf(direction) != signf(velocity.x)
			if is_braking:
				velocity.x = move_toward(velocity.x, 0.0, air_brake * delta)
			else:
				velocity.x = move_toward(velocity.x, direction * move_speed, air_accel * delta)
		elif air_drag > 0.0:
			velocity.x = move_toward(velocity.x, 0.0, air_drag * delta)

	# 6. Drop through one-way platforms (Down + Jump) or execute buffered/coyote jump
	if is_on_floor() and holding_down and Input.is_action_just_pressed("jump"):
		position.y += 2.0
		_is_prone = false
		_is_prone_attacking = false
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0
	elif not holding_down and _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = jump_velocity
		_is_prone = false
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0

	# 7. Optional variable jump height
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
	_is_prone = false
	_is_attacking = false
	_is_prone_attacking = false
	_is_landing = false
	_current_ladder = ladder
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	velocity = Vector2.ZERO
	global_position.x = ladder.global_position.x


func _stop_climbing() -> void:
	_is_climbing = false
	_current_ladder = null


# --- ANIMATION & HELD GEAR STATE MACHINE ---

func _start_attack_animation(anim_override: StringName = &"") -> void:
	_is_attacking = true
	_is_prone_attacking = false
	_is_landing = false
	if is_on_floor():
		velocity.x = 0.0
	var chosen: StringName = anim_override if anim_override != &"" else _get_attack_animation()
	if not sprite or not sprite.sprite_frames or not sprite.sprite_frames.has_animation(chosen):
		chosen = &"attack"
	_set_animation(chosen, false, true)


func _start_prone_attack_animation() -> void:
	_is_attacking = true
	_is_prone_attacking = true
	_is_landing = false
	if is_on_floor():
		velocity.x = 0.0
	_set_animation(&"prone_attack", false, true)


func _start_ranged_melee_animation() -> void:
	_is_attacking = true
	_is_prone_attacking = false
	_is_landing = false
	if is_on_floor():
		velocity.x = 0.0
	_set_animation(&"attack_swing", false, true)


func _get_attack_animation() -> StringName:
	var anim: StringName = _get_active_weapon().attack_animation
	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation(anim):
		return anim
	return &"attack"


func _is_attack_animation(anim_name: StringName) -> bool:
	return anim_name == &"attack" or anim_name == &"prone_attack" or String(anim_name).begins_with("attack_")


func _update_held_gear() -> void:
	_update_held_weapon()
	_update_held_shield()
	_update_nocked_ammo()


func _update_held_weapon() -> void:
	if not held_weapon or not sprite:
		return
	var weapon: WeaponData = _get_active_weapon()
	var tex: Texture2D = weapon.held_texture
	var anim: StringName = sprite.animation
	var is_claw: bool = weapon.wield_stance == &"2h_claw"

	# Hide held weapon when unarmed or during baked dagger slash animation
	if tex == null or weapon.is_unarmed:
		held_weapon.visible = false
		return
	if anim == &"attack_dagger":
		held_weapon.visible = false
		return

	var anchors: Array = HAND_ANCHORS.get(anim, [])
	if anchors.is_empty():
		held_weapon.visible = false
		return

	var idx: int = clampi(sprite.frame, 0, anchors.size() - 1)
	var a: Vector3 = anchors[idx]
	var pos := Vector2(a.x, a.y)
	var rot_deg: float = a.z
	var z_ord: int = 1

	# Compute gentle body bob for back/chest/climb/prone stances
	var body_bob: float = 0.0
	if anim == &"idle" and sprite.frame in [2, 3, 4]:
		body_bob = -1.0
	elif anim == &"walk":
		body_bob = [0.0, 1.0, 0.0, -1.0, 0.0, 1.0, 0.0, -1.0][clampi(sprite.frame, 0, 7)]
	elif anim == &"jump":
		body_bob = [1.5, -2.0, -2.0, -1.0][clampi(sprite.frame, 0, 3)]
	elif anim == &"fall":
		body_bob = [-1.0, 0.0][clampi(sprite.frame, 0, 1)]
	elif anim == &"land":
		body_bob = [2.0, 1.0][clampi(sprite.frame, 0, 1)]
	elif anim == &"climb":
		body_bob = [0.0, -1.0, 0.0, 1.0, 0.0, -1.0, 0.0, 1.0][clampi(sprite.frame, 0, 7)]
	elif anim == &"prone":
		body_bob = [0.0, 0.0, -1.0, 0.0][clampi(sprite.frame, 0, 3)]

	if anim == &"climb":
		if is_claw:
			# Claw ALWAYS stays mounted right on the player's climbing hand!
			pos = Vector2(a.x, a.y)
			rot_deg = a.z
			z_ord = 1
		else:
			# ALL other weapons (including Staff) strap diagonally onto the player's back (on top of Shield z=1)!
			pos = Vector2(0.0, 3.0 + body_bob)
			rot_deg = 0.0 if weapon.wield_stance == &"2h_bow" else 50.0
			z_ord = 2
	elif anim == &"prone" or anim == &"prone_attack":
		if is_claw:
			# Claw ALWAYS stays mounted on the player's hand while prone & prone-attacking!
			pos = Vector2(a.x, a.y)
			rot_deg = a.z
			z_ord = 1
		else:
			# ALL other weapons rest flat along the player's horizontal back (on top of Shield z=1)!
			pos = Vector2(-7.0, 15.0 + body_bob)
			rot_deg = 178.0
			z_ord = 2
	elif anim == &"attack_2h_swing":
		# Professional two-handed Vom Tag overhead cleave (behind head on wind-up/re-sling, sweeping in front on cleave!)
		pos = Vector2(a.x, a.y)
		rot_deg = a.z
		z_ord = -1 if idx in [0, 1, 7] else 1
	elif anim == &"attack_thrust":
		# Professional fencing / spear / longsword horizontal lunge!
		var slide_extra: float = 0.0
		if weapon.wield_stance in [&"2h_heavy", &"2h_pole", &"1h_staff"]:
			slide_extra = [-1.0, -1.0, 1.5, 2.0, 1.5, 0.0, -0.5, 0.0][idx]
		pos = Vector2(a.x + slide_extra, a.y)
		rot_deg = a.z
		if idx == 7 and weapon.wield_stance in [&"2h_heavy", &"2h_pole"]:
			pos = Vector2(-2.5, 3.0)
			rot_deg = 50.0
			z_ord = -1
		else:
			z_ord = 1
	elif anim == &"attack_claw_throw":
		# Authentic Shinobi / MapleStory Assassin throwing-star & knife whip-flick!
		pos = Vector2(a.x, a.y)
		rot_deg = a.z
		z_ord = 1
	elif anim == &"attack_swing":
		# Professional 1H martial diagonal cut (or ranged melee whack!)
		pos = Vector2(a.x, a.y)
		rot_deg = a.z
		z_ord = 1
	elif anim == &"attack_bow":
		# Bow draw & release: swap to taut drawn-string bow on frames 2..4!
		pos = Vector2(a.x, a.y)
		rot_deg = a.z
		z_ord = 1
		if sprite.frame in [2, 3, 4]:
			tex = HELD_BOW_DRAWN
	elif anim == &"attack_crossbow":
		# Light Crossbow & Heavy Crossbow bolt-nock, aim, and recoil cycle!
		if weapon.wield_stance == &"2h_crossbow":
			var ha: Vector3 = HEAVY_CROSSBOW_ATTACK_ANCHORS[clampi(sprite.frame, 0, HEAVY_CROSSBOW_ATTACK_ANCHORS.size() - 1)]
			pos = Vector2(ha.x, ha.y)
			rot_deg = ha.z
		else:
			pos = Vector2(a.x, a.y)
			rot_deg = a.z
		z_ord = 1
	elif anim == &"attack":
		# Straight forward lunge/jab
		pos = Vector2(a.x, a.y)
		rot_deg = 0.0
		z_ord = 1
	else:
		# Authentic idle / walk / jump wielding stance per weapon category!
		match weapon.wield_stance:
			&"1h_blade":
				# Held casually in near hand, sits cleanly on top of back shield
				pos = Vector2(a.x, a.y)
				rot_deg = a.z
				z_ord = 1
			&"1h_staff":
				# Gripped at the middle of the shaft; rests upright on the ground when idle, lifts while moving!
				if anim == &"idle" or anim == &"land":
					pos = Vector2(8.0, 9.5 + body_bob * 0.2)
					rot_deg = -88.0
				else:
					pos = Vector2(7.5, 6.0 + body_bob)
					rot_deg = -74.0 + (a.z - 22.0) * 0.25
				z_ord = 1
			&"2h_heavy", &"2h_pole":
				# All 2H melee weapons (2H Sword/Axe/Hammer/Spear/Polearm) slung diagonally across the back:
				# long handle sticks clearly out past the upper shoulder, weapon head hangs close to the ground!
				# z_index = -1 sits cleanly on top of a back-slung shield (z_index = -2).
				var walk_sway: float = (a.z - 22.0) * 0.18 if anim == &"walk" else 0.0
				pos = Vector2(-2.5, 3.0 + body_bob)
				rot_deg = 50.0 + walk_sway
				z_ord = -1
			&"2h_bow":
				# Real-life proficient archer low-ready carry: gripped by riser in front hand, canted naturally forward-down!
				var bow_sway: float = (a.z - 22.0) * 0.16 if anim == &"walk" else 0.0
				pos = Vector2(3.5, 10.5 + body_bob)
				rot_deg = 38.0 + bow_sway
				z_ord = 1
			&"1h_crossbow":
				# Compact 1-Handed Light Crossbow held at the near hand (leaves off-hand free for Shield!)
				pos = Vector2(a.x + 2.5, a.y - 1.5)
				rot_deg = 6.0 + (a.z - 22.0) * 0.25
				z_ord = 1
			&"2h_crossbow":
				# Real-life proficient low-ready crossbow carry: rear hand on stock/grip, front hand on forestock, prod angled safely down-forward!
				var xb_sway: float = (a.z - 22.0) * 0.15 if anim == &"walk" else 0.0
				pos = Vector2(0.5, 8.5 + body_bob)
				rot_deg = 26.0 + xb_sway
				z_ord = 1
			&"2h_claw":
				# Claw is ALWAYS strapped directly onto the player's near hand!
				pos = Vector2(a.x + 1.2, a.y)
				rot_deg = a.z
				z_ord = 1

	held_weapon.texture = tex
	held_weapon.z_index = z_ord
	held_weapon.visible = true
	if sprite.flip_h:
		held_weapon.flip_h = true
		held_weapon.position = Vector2(-pos.x, pos.y)
		held_weapon.rotation_degrees = -rot_deg
	else:
		held_weapon.flip_h = false
		held_weapon.position = pos
		held_weapon.rotation_degrees = rot_deg


func _update_held_shield() -> void:
	if not held_shield or not sprite:
		return
	var anim: StringName = sprite.animation
	if equipped_shield == null or equipped_shield.held_texture == null:
		held_shield.visible = false
		return

	held_shield.texture = equipped_shield.held_texture
	held_shield.visible = true
	var bob_y: float = 0.0
	if anim == &"idle" and sprite.frame in [2, 3, 4]:
		bob_y = -1.0
	elif anim == &"walk":
		bob_y = [0.0, 1.0, 0.0, -1.0, 0.0, 1.0, 0.0, -1.0][clampi(sprite.frame, 0, 7)]
	elif anim == &"jump":
		bob_y = [1.5, -2.0, -2.0, -1.0][clampi(sprite.frame, 0, 3)]
	elif anim == &"fall":
		bob_y = [-1.0, 0.0][clampi(sprite.frame, 0, 1)]
	elif anim == &"land":
		bob_y = [2.0, 1.0][clampi(sprite.frame, 0, 1)]
	elif anim == &"climb":
		bob_y = [0.0, -1.0, 0.0, 1.0, 0.0, -1.0, 0.0, 1.0][clampi(sprite.frame, 0, 7)]
	elif anim == &"prone":
		bob_y = [0.0, 0.0, -1.0, 0.0][clampi(sprite.frame, 0, 3)]

	var pos := Vector2.ZERO
	var rot_deg: float = 0.0
	if anim == &"climb":
		# Strapped visibly right on the climbing character's back (underneath weapon at z=2!)
		pos = Vector2(0.0, 4.0 + bob_y)
		rot_deg = 0.0
		held_shield.z_index = 1
	elif anim == &"prone" or anim == &"prone_attack":
		# Resting flat along the character's horizontal back (underneath weapon at z=2!)
		pos = Vector2(-6.5, 16.5 + bob_y)
		rot_deg = 86.0
		held_shield.z_index = 1
	else:
		# Shield sits strapped on the player's back (z=-2, underneath weapons) when not in use,
		# and swings forward into an active off-hand guard (z=-1) while attacking or blocking!
		var in_use: bool = _is_attack_animation(anim) or (Time.get_ticks_msec() < _shield_guard_until_ms)
		var base_anchor: Vector2 = SHIELD_ANCHOR_GUARD if in_use else SHIELD_ANCHOR_BACK
		held_shield.z_index = -1 if in_use else -2
		pos = Vector2(base_anchor.x, base_anchor.y + bob_y)
		rot_deg = 0.0

	if sprite.flip_h:
		held_shield.flip_h = true
		held_shield.position = Vector2(-pos.x, pos.y)
		held_shield.rotation_degrees = -rot_deg
	else:
		held_shield.flip_h = false
		held_shield.position = pos
		held_shield.rotation_degrees = rot_deg


func _update_nocked_ammo() -> void:
	if not nocked_ammo or not sprite:
		return
	var anim: StringName = sprite.animation
	var f: int = sprite.frame

	if anim == &"attack_bow" and f in [1, 2, 3, 4]:
		# Visible nocked arrow pulling smoothly back with the bowstring before release on frame 5!
		var arrow_offsets: Dictionary = {
			1: Vector2(10.0, 2.5),
			2: Vector2( 8.2, 2.5),
			3: Vector2( 6.0, 2.5),
			4: Vector2( 5.5, 2.5),
		}
		var pos: Vector2 = arrow_offsets[f]
		nocked_ammo.texture = PROJ_ARROW_TEX
		nocked_ammo.z_index = 2
		nocked_ammo.visible = true
		if sprite.flip_h:
			nocked_ammo.flip_h = true
			nocked_ammo.position = Vector2(-pos.x, pos.y)
			nocked_ammo.rotation_degrees = 0.0
		else:
			nocked_ammo.flip_h = false
			nocked_ammo.position = pos
			nocked_ammo.rotation_degrees = 0.0
		return

	if anim == &"attack_crossbow" and f in [1, 2, 3, 4]:
		# Visible steel bolt dropping onto the crossbow rail, locking in, and aiming before fire on frame 5!
		var is_heavy: bool = _get_active_weapon().wield_stance == &"2h_crossbow"
		var bolt_poses: Dictionary = {
			1: Vector3( 8.5, 2.0, 16.0) if is_heavy else Vector3(7.0, 2.0, 18.0),
			2: Vector3( 9.5, 4.5,  4.0) if is_heavy else Vector3(7.5, 4.5,  6.0),
			3: Vector3(12.0, 3.5,  0.0) if is_heavy else Vector3(9.5, 3.5,  0.0),
			4: Vector3(12.0, 3.5,  0.0) if is_heavy else Vector3(9.5, 3.5,  0.0),
		}
		var bp: Vector3 = bolt_poses[f]
		nocked_ammo.texture = PROJ_BOLT_TEX
		nocked_ammo.z_index = 2
		nocked_ammo.visible = true
		if sprite.flip_h:
			nocked_ammo.flip_h = true
			nocked_ammo.position = Vector2(-bp.x, bp.y)
			nocked_ammo.rotation_degrees = -bp.z
		else:
			nocked_ammo.flip_h = false
			nocked_ammo.position = Vector2(bp.x, bp.y)
			nocked_ammo.rotation_degrees = bp.z
		return

	nocked_ammo.visible = false


func _update_animation() -> void:
	var on_floor: bool = is_on_floor()

	if _is_climbing:
		_is_prone = false
		_is_attacking = false
		_is_prone_attacking = false
		_is_landing = false
		_was_on_floor = false
		_set_animation(&"climb", absf(velocity.y) <= 1.0)
		return

	if _is_attacking:
		# If player stood up mid-prone-attack, cancel prone attack cleanly
		if _is_prone_attacking and not _is_prone:
			_is_attacking = false
			_is_prone_attacking = false
		else:
			_was_on_floor = on_floor
			return

	if not on_floor:
		_is_prone = false
		_is_landing = false
		_was_on_floor = false
		if velocity.y < 0.0:
			_set_animation(&"jump", false)
		else:
			_set_animation(&"fall", false)
		return

	if _is_prone:
		_is_landing = false
		_was_on_floor = true
		_set_animation(&"prone", false)
		return

	if not _was_on_floor:
		_was_on_floor = true
		if absf(velocity.x) <= 15.0:
			_is_landing = true
			_set_animation(&"land", false, true)
			return

	if absf(velocity.x) > 10.0:
		_is_landing = false
		_set_animation(&"walk", false)
	elif not _is_landing:
		_set_animation(&"idle", false)


func _set_animation(anim_name: StringName, paused: bool, restart: bool = false) -> void:
	synced_anim = String(anim_name)
	synced_anim_paused = paused
	if not sprite or not sprite.sprite_frames or not sprite.sprite_frames.has_animation(anim_name):
		return

	if anim_name == &"prone_attack":
		sprite.speed_scale = get_prone_anim_speed_scale()  # Prone attack always plays at Bare Fists speed!
	elif _is_attack_animation(anim_name):
		sprite.speed_scale = get_attack_anim_speed_scale()
	else:
		sprite.speed_scale = 1.0

	if restart:
		sprite.stop()
		sprite.play(anim_name)
	elif sprite.animation != anim_name:
		sprite.play(anim_name)

	if paused:
		sprite.pause()
	elif not sprite.is_playing() and sprite.sprite_frames.get_animation_loop(anim_name):
		sprite.play(anim_name)
	_update_held_gear()


func _apply_synced_animation() -> void:
	var anim_name := StringName(synced_anim)
	if not sprite or not sprite.sprite_frames or not sprite.sprite_frames.has_animation(anim_name):
		return

	if anim_name == &"prone_attack":
		sprite.speed_scale = get_prone_anim_speed_scale()
	elif _is_attack_animation(anim_name):
		sprite.speed_scale = get_attack_anim_speed_scale()
	else:
		sprite.speed_scale = 1.0

	if sprite.animation != anim_name:
		sprite.play(anim_name)

	if synced_anim_paused:
		sprite.pause()
	elif not sprite.is_playing() and sprite.sprite_frames.get_animation_loop(anim_name):
		sprite.play(anim_name)
	_update_held_gear()


func _on_sprite_animation_finished() -> void:
	if _is_attack_animation(sprite.animation):
		_is_attacking = false
		_is_prone_attacking = false
		if is_multiplayer_authority():
			_update_animation()
		else:
			_apply_synced_animation()
	elif sprite.animation == &"land":
		_is_landing = false
		if is_multiplayer_authority():
			_update_animation()


# --- INVENTORY, AMMO, SHIELD & WEAPON SYSTEM ---

func _init_starter_inventory() -> void:
	inventory.clear()
	inventory.resize(INVENTORY_SIZE)
	var slot_i: int = 0
	for entry in STARTER_ITEM_LOADOUT:
		if slot_i >= INVENTORY_SIZE:
			break
		var path: String = entry[0]
		var cnt: int = entry[1]
		if ResourceLoader.exists(path):
			var res := load(path)
			if res is Resource:
				inventory[slot_i] = {"item": res, "count": cnt}
				slot_i += 1
	inventory_changed.emit()


func _get_bare_fists() -> WeaponData:
	if _default_weapon == null:
		if ResourceLoader.exists(BARE_FISTS_PATH):
			var loaded := load(BARE_FISTS_PATH)
			if loaded is WeaponData:
				_default_weapon = loaded
		if _default_weapon == null:
			_default_weapon = WeaponData.new()
			_default_weapon.weapon_name = "Bare Fists"
			_default_weapon.is_unarmed = true
			_default_weapon.attack_cooldown_ms = 1286
			_default_weapon.attack_speed = 1.4
			_default_weapon.attack_box_size = Vector2(22.0, 8.0)
			_default_weapon.attack_box_offset = Vector2(18.0, -3.0)
			_default_weapon.min_damage = 1
			_default_weapon.max_damage = 1
			_default_weapon.level_damage_scale = 0.05
			_default_weapon.crit_chance = 0.1
	return _default_weapon


func _get_active_weapon() -> WeaponData:
	if equipped_weapon != null:
		return equipped_weapon
	return _get_bare_fists()


func is_unarmed() -> bool:
	return _get_active_weapon().is_unarmed


func get_total_defense() -> int:
	var shield_def: int = equipped_shield.defense if equipped_shield != null else 0
	var vit_def: int = int(floor(float(maxi(0, stat_vit - BASE_ATTRIBUTE_VALUE)) / 3.0))
	return shield_def + vit_def


func get_total_dodge_chance() -> float:
	var agi_bonus: float = float(maxi(0, stat_agi - BASE_ATTRIBUTE_VALUE)) * 0.0025
	return clampf(dodge_chance + agi_bonus, 0.0, 0.40)


func get_total_crit_chance() -> float:
	var luk_bonus: float = float(maxi(0, stat_luk - BASE_ATTRIBUTE_VALUE)) * 0.003
	return clampf(_get_active_weapon().crit_chance + luk_bonus, 0.0, 0.85)


func get_stat_damage_bonus(weapon: WeaponData) -> int:
	if weapon == null or weapon.is_unarmed or weapon.magic_attack > 0:
		return 0
	if weapon.ammo_type in ["arrow", "bolt"]:
		return int(floor(float(maxi(0, stat_dex - BASE_ATTRIBUTE_VALUE)) * 0.5))
	if weapon.wield_stance == &"2h_claw" or weapon.swing_animation == &"attack_dagger":
		return int(floor(float(maxi(0, stat_luk - BASE_ATTRIBUTE_VALUE)) * 0.5))
	return int(floor(float(maxi(0, stat_str - BASE_ATTRIBUTE_VALUE)) * 0.5))


func get_total_magic_attack() -> int:
	var w: WeaponData = _get_active_weapon()
	if w.magic_attack <= 0:
		return 0
	return w.magic_attack + maxi(0, stat_int - BASE_ATTRIBUTE_VALUE)


func allocate_stat(stat_key: String) -> void:
	if stat_points <= 0:
		return
	if multiplayer.has_multiplayer_peer():
		if multiplayer.is_server():
			_apply_stat_allocation(stat_key)
		elif is_multiplayer_authority():
			request_allocate_stat.rpc_id(1, stat_key)
	else:
		_apply_stat_allocation(stat_key)


@rpc("any_peer", "reliable")
func request_allocate_stat(stat_key: String) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	_apply_stat_allocation(stat_key)


func _apply_stat_allocation(stat_key: String) -> void:
	if stat_points <= 0:
		return
	match stat_key:
		"str":
			stat_str += 1
		"dex":
			stat_dex += 1
		"int":
			stat_int += 1
		"luk":
			stat_luk += 1
		"agi":
			stat_agi += 1
		"vit":
			stat_vit += 1
			max_hp += 12
			current_hp = mini(max_hp, current_hp + 12)
		_:
			return
	stat_points -= 1
	_on_weapon_updated()
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_sync_stats.rpc(level, current_hp, max_hp, current_exp, exp_to_next)
		_sync_attributes.rpc(stat_points, stat_str, stat_dex, stat_int, stat_luk, stat_agi, stat_vit)
	else:
		stats_changed.emit()


@rpc("any_peer", "call_local", "reliable")
func _sync_attributes(p_pts: int, p_str: int, p_dex: int, p_int: int, p_luk: int, p_agi: int, p_vit: int) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	stat_points = p_pts
	stat_str = p_str
	stat_dex = p_dex
	stat_int = p_int
	stat_luk = p_luk
	stat_agi = p_agi
	stat_vit = p_vit
	_on_weapon_updated()
	stats_changed.emit()


func get_shield_block_chance(monster_attack: int = 12) -> float:
	if equipped_shield == null:
		return 0.0
	# Flat 3% base block chance while wearing a shield, scaling with DEF vs monster attack, capped at 20%!
	var ratio: float = float(get_total_defense()) / maxf(1.0, float(monster_attack))
	return clampf(0.03 + ratio * 0.17, 0.03, 0.20)


func get_ammo_count(ammo_type: String) -> int:
	if ammo_type == "":
		return 0
	var total: int = 0
	for slot in inventory:
		if slot is Dictionary and slot.get("item") is AmmoData:
			var a := slot["item"] as AmmoData
			if a.ammo_type == ammo_type:
				total += int(slot.get("count", 0))
	return total


func consume_ammo(ammo_type: String) -> AmmoData:
	if ammo_type == "":
		return null
	for i in range(inventory.size()):
		var slot = inventory[i]
		if slot is Dictionary and slot.get("item") is AmmoData:
			var a := slot["item"] as AmmoData
			if a.ammo_type == ammo_type and int(slot.get("count", 0)) > 0:
				slot["count"] = int(slot["count"]) - 1
				if slot["count"] <= 0:
					inventory[i] = null
				inventory_changed.emit()
				return a
	return null


func get_active_ammo(ammo_type: String) -> AmmoData:
	if ammo_type == "":
		return null
	for slot in inventory:
		if slot is Dictionary and slot.get("item") is AmmoData:
			var a := slot["item"] as AmmoData
			if a.ammo_type == ammo_type and int(slot.get("count", 0)) > 0:
				return a
	return null


func prioritize_ammo_slot(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= inventory.size():
		return false
	var slot = inventory[slot_index]
	if not (slot is Dictionary) or not (slot.get("item") is AmmoData):
		return false
	var target_ammo := slot["item"] as AmmoData
	# Swap with the earliest slot of the same ammo_type so this stack is consumed first!
	for i in range(slot_index):
		var other = inventory[i]
		if other is Dictionary and other.get("item") is AmmoData:
			if (other["item"] as AmmoData).ammo_type == target_ammo.ammo_type:
				inventory[i] = slot
				inventory[slot_index] = other
				inventory_changed.emit()
				if multiplayer.has_multiplayer_peer() and not multiplayer.is_server() and is_multiplayer_authority():
					request_prioritize_ammo.rpc_id(1, slot_index)
				return true
	return false


@rpc("any_peer", "reliable")
func request_prioritize_ammo(slot_index: int) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	prioritize_ammo_slot(slot_index)


func _ammo_label(ammo_type: String) -> String:
	match ammo_type:
		"arrow": return "Arrows"
		"bolt": return "Crossbow Bolts"
		"star": return "Stars / Knives"
		_: return "Ammo"


func _find_empty_slot() -> int:
	for i in range(inventory.size()):
		if inventory[i] == null:
			return i
	return -1


func _on_weapon_updated() -> void:
	_ranged_shot_token += 1
	var weapon: WeaponData = _get_active_weapon()
	var stat_dmg: int = get_stat_damage_bonus(weapon)
	attack_cooldown_ms = get_attack_cooldown_ms()
	attack_box_size = weapon.attack_box_size
	attack_box_offset = weapon.attack_box_offset
	min_damage = weapon.get_effective_min_damage(_level_min_damage_bonus) + stat_dmg
	max_damage = weapon.get_effective_max_damage(_level_max_damage_bonus) + stat_dmg
	crit_chance = get_total_crit_chance()
	_update_held_gear()
	weapon_changed.emit(weapon)


func _on_shield_updated() -> void:
	_update_held_gear()
	shield_changed.emit(equipped_shield)


func equip_from_inventory(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= inventory.size():
		return false
	var slot = inventory[slot_index]
	if not (slot is Dictionary):
		return false
	var item: Resource = slot.get("item")

	if item is WeaponData:
		var new_weapon := item as WeaponData
		var previous: WeaponData = _get_active_weapon()
		# 2-Handed weapons cannot be used with a Shield -> auto-unequip Shield into Inventory!
		if new_weapon.is_two_handed and equipped_shield != null:
			var prev_shield: ShieldData = equipped_shield
			var empty_for_shield: int = _find_empty_slot()
			if empty_for_shield == -1 and previous != null and not previous.is_unarmed:
				return false  # Not enough room to unequip both
			if previous != null and not previous.is_unarmed:
				inventory[slot_index] = {"item": previous, "count": 1}
				inventory[empty_for_shield] = {"item": prev_shield, "count": 1}
			else:
				inventory[slot_index] = {"item": prev_shield, "count": 1}
			equip_shield(null)
		else:
			if previous != null and not previous.is_unarmed:
				inventory[slot_index] = {"item": previous, "count": 1}
			else:
				inventory[slot_index] = null

		equip_weapon(new_weapon)
		inventory_changed.emit()
		return true

	if item is ShieldData:
		var new_shield := item as ShieldData
		var cur_weapon: WeaponData = _get_active_weapon()
		var prev_shield: ShieldData = equipped_shield

		# Equipping a Shield while holding a 2H weapon auto-unequips the 2H weapon!
		if cur_weapon.is_two_handed:
			if prev_shield != null:
				var extra_slot: int = _find_empty_slot()
				if extra_slot == -1:
					return false
				inventory[slot_index] = {"item": prev_shield, "count": 1}
				inventory[extra_slot] = {"item": cur_weapon, "count": 1}
			else:
				inventory[slot_index] = {"item": cur_weapon, "count": 1}
			equip_weapon(_get_bare_fists())
		else:
			if prev_shield != null:
				inventory[slot_index] = {"item": prev_shield, "count": 1}
			else:
				inventory[slot_index] = null

		equip_shield(new_shield)
		inventory_changed.emit()
		return true

	return false


func unequip_weapon() -> bool:
	var current: WeaponData = _get_active_weapon()
	if current.is_unarmed:
		return false
	var empty_idx: int = _find_empty_slot()
	if empty_idx == -1:
		return false
	inventory[empty_idx] = {"item": current, "count": 1}
	equip_weapon(_get_bare_fists())
	inventory_changed.emit()
	return true


func unequip_shield() -> bool:
	if equipped_shield == null:
		return false
	var empty_idx: int = _find_empty_slot()
	if empty_idx == -1:
		return false
	inventory[empty_idx] = {"item": equipped_shield, "count": 1}
	equip_shield(null)
	inventory_changed.emit()
	return true


func equip_weapon(weapon: WeaponData) -> void:
	equipped_weapon = weapon if weapon != null else _get_bare_fists()
	var active: WeaponData = _get_active_weapon()
	if multiplayer.has_multiplayer_peer():
		if multiplayer.is_server():
			_sync_weapon_path.rpc(active.resource_path)
		elif is_multiplayer_authority() and active.resource_path != "":
			request_equip_weapon.rpc_id(1, active.resource_path)


func equip_shield(shield: ShieldData) -> void:
	equipped_shield = shield
	var spath: String = shield.resource_path if shield != null else ""
	if multiplayer.has_multiplayer_peer():
		if multiplayer.is_server():
			_sync_shield_path.rpc(spath)
		elif is_multiplayer_authority():
			request_equip_shield.rpc_id(1, spath)


@rpc("any_peer", "reliable")
func request_equip_weapon(weapon_resource_path: String) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	if not weapon_resource_path.begins_with("res://") or not ResourceLoader.exists(weapon_resource_path):
		return
	var loaded := load(weapon_resource_path)
	if loaded is WeaponData:
		if (loaded as WeaponData).is_two_handed and equipped_shield != null:
			equip_shield(null)
		equip_weapon(loaded)


@rpc("any_peer", "reliable")
func request_equip_shield(shield_resource_path: String) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	if shield_resource_path == "":
		equip_shield(null)
		return
	if not shield_resource_path.begins_with("res://") or not ResourceLoader.exists(shield_resource_path):
		return
	var loaded := load(shield_resource_path)
	if loaded is ShieldData:
		if _get_active_weapon().is_two_handed:
			equip_weapon(_get_bare_fists())
		equip_shield(loaded)


@rpc("any_peer", "call_local", "reliable")
func _sync_weapon_path(weapon_resource_path: String) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	if weapon_resource_path != "" and ResourceLoader.exists(weapon_resource_path):
		var loaded := load(weapon_resource_path)
		if loaded is WeaponData:
			equipped_weapon = loaded
			return
	equipped_weapon = _get_bare_fists()


@rpc("any_peer", "call_local", "reliable")
func _sync_shield_path(shield_resource_path: String) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	if shield_resource_path != "" and ResourceLoader.exists(shield_resource_path):
		var loaded := load(shield_resource_path)
		if loaded is ShieldData:
			equipped_shield = loaded
			return
	equipped_shield = null


func get_weapon_attack() -> int:
	return _get_active_weapon().weapon_attack


func get_magic_attack() -> int:
	return _get_active_weapon().magic_attack


func get_attack_cooldown_ms() -> int:
	var base_cd: int = _get_active_weapon().get_effective_cooldown_ms()
	var agi_mult: float = 1.0 + float(maxi(0, stat_agi - BASE_ATTRIBUTE_VALUE)) * 0.005
	return maxi(100, int(round(float(base_cd) / agi_mult)))


func get_attack_anim_speed_scale() -> float:
	return clampf(BASE_ATTACK_COOLDOWN_MS / float(get_attack_cooldown_ms()), 0.25, 3.0)


func get_prone_anim_speed_scale() -> float:
	return clampf(BASE_ATTACK_COOLDOWN_MS / float(_get_bare_fists().get_effective_cooldown_ms()), 0.25, 3.0)


func _get_player_half_height() -> float:
	if collision_shape and collision_shape.shape is RectangleShape2D:
		return (collision_shape.shape as RectangleShape2D).size.y * 0.5
	return 40.0


func _get_enemy_world_rect(enemy: Node2D) -> Rect2:
	var col := enemy.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col and col.shape is RectangleShape2D:
		var sz: Vector2 = (col.shape as RectangleShape2D).size * col.global_scale
		return Rect2(col.global_position - sz * 0.5, sz)
	return Rect2(enemy.global_position - Vector2(16.0, 16.0), Vector2(32.0, 32.0))


func _get_weapon_melee_hit_rect(weapon: WeaponData, facing: float, is_stab: bool = false) -> Rect2:
	var box_offset: Vector2 = weapon.stab_box_offset if is_stab else weapon.attack_box_offset
	var box_size: Vector2 = weapon.stab_box_size if is_stab else weapon.attack_box_size
	var box_x: float = global_position.x + box_offset.x if facing > 0.0 else global_position.x - box_offset.x - box_size.x
	var box_y: float = global_position.y + box_offset.y
	var hit_bottom: float = maxf(box_y + box_size.y, global_position.y + _get_player_half_height())
	return Rect2(Vector2(box_x, box_y), Vector2(box_size.x, hit_bottom - box_y))


func _has_point_blank_enemy(weapon: WeaponData, facing: float) -> bool:
	var hit_rect: Rect2 = _get_weapon_melee_hit_rect(weapon, facing, false)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not (enemy is Node2D) or not enemy.has_method("take_damage"):
			continue
		if hit_rect.intersects(_get_enemy_world_rect(enemy)):
			return true
	return false


# --- SERVER-AUTHORITATIVE COMBAT, PROJECTILES, DAMAGE & LEVELING ---

@rpc("any_peer", "reliable")
func request_attack(is_prone_attack: bool = false, attack_variant: String = "swing") -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return

	# Prone attacks ALWAYS use Bare Fists stats & cooldown!
	var weapon: WeaponData = _get_bare_fists() if is_prone_attack else _get_active_weapon()

	# Server-side ground-only guard for Bows & Crossbows
	if not is_prone_attack and not weapon.can_attack_in_air:
		if (is_multiplayer_authority() and not is_on_floor()) or (synced_anim in ["jump", "fall"]):
			return

	var cooldown_ms: int = weapon.get_effective_cooldown_ms()
	var now: int = Time.get_ticks_msec()
	if now - _last_attack_ms < cooldown_ms - 50:
		return
	_last_attack_ms = now

	var facing: float = -1.0 if sprite.flip_h else 1.0

	# --- RANGED WEAPON (Bow / Crossbow / Claw) ---
	if not is_prone_attack and weapon.is_ranged:
		var has_ammo: bool = (weapon.ammo_type == "") or (get_ammo_count(weapon.ammo_type) > 0)
		var do_melee_whack: bool = (attack_variant == "whack") or (not has_ammo) or _has_point_blank_enemy(weapon, facing)

		if do_melee_whack:
			# Swing the Bow / Crossbow / Claw in melee for 1% damage (99% weaker than ammo attack!)
			var anim_speed_scale: float = get_attack_anim_speed_scale()
			_play_attack_effect.rpc(
				facing,
				"attack_swing",
				"swing",
				weapon.attack_box_size,
				weapon.attack_box_offset,
				weapon.attack_effect_color,
				anim_speed_scale
			)
			var whack_rect: Rect2 = _get_weapon_melee_hit_rect(weapon, facing, false)
			var closest_whack: Node2D = null
			var closest_whack_dist_sq: float = INF
			for enemy in get_tree().get_nodes_in_group("enemies"):
				if not (enemy is Node2D) or not enemy.has_method("take_damage"):
					continue
				if whack_rect.intersects(_get_enemy_world_rect(enemy)):
					var dist_sq: float = (enemy.global_position - global_position).length_squared()
					if dist_sq < closest_whack_dist_sq:
						closest_whack_dist_sq = dist_sq
						closest_whack = enemy
			if closest_whack:
				var ref_ammo: AmmoData = get_active_ammo(weapon.ammo_type)
				var ammo_bonus: int = ref_ammo.bonus_damage if ref_ammo != null else 0
				var is_crit: bool = randf() < get_total_crit_chance()
				var stat_dmg_b: int = get_stat_damage_bonus(weapon)
				var full_ranged_dmg: int = randi_range(
					weapon.get_effective_min_damage(_level_min_damage_bonus) + ammo_bonus + stat_dmg_b,
					weapon.get_effective_max_damage(_level_max_damage_bonus) + ammo_bonus + stat_dmg_b
				)
				if is_crit:
					full_ranged_dmg = maxi(1, int(round(full_ranged_dmg * 1.6)))
				# 99% weaker than attacking with ammunition (1% of ranged damage, minimum 1)
				var whack_dmg: int = maxi(1, int(round(float(full_ranged_dmg) * weapon.melee_whack_damage_scale)))
				closest_whack.take_damage(whack_dmg, is_crit, self)
			return

		var ammo_used: AmmoData = null
		if weapon.ammo_type != "":
			ammo_used = consume_ammo(weapon.ammo_type)
			if ammo_used == null:
				return

		var proj_tex_path: String = ""
		var bonus_dmg: int = 0
		var spin_deg: float = weapon.projectile_spin_speed
		if ammo_used != null:
			bonus_dmg = ammo_used.bonus_damage
			if ammo_used.projectile_texture:
				proj_tex_path = ammo_used.projectile_texture.resource_path
			if ammo_used.spin_speed != 0.0:
				spin_deg = ammo_used.spin_speed
		elif weapon.projectile_texture != null:
			proj_tex_path = weapon.projectile_texture.resource_path

		var is_crit: bool = randf() < get_total_crit_chance()
		var stat_dmg_r: int = get_stat_damage_bonus(weapon)
		var dmg: int = randi_range(
			weapon.get_effective_min_damage(_level_min_damage_bonus) + bonus_dmg + stat_dmg_r,
			weapon.get_effective_max_damage(_level_max_damage_bonus) + bonus_dmg + stat_dmg_r
		)
		if is_crit:
			dmg = maxi(1, int(round(dmg * 1.6)))

		var anim_speed_scale: float = get_attack_anim_speed_scale()
		_play_attack_effect.rpc(
			facing,
			String(weapon.attack_animation),
			"none",
			weapon.attack_box_size,
			weapon.attack_box_offset,
			weapon.attack_effect_color,
			anim_speed_scale
		)

		# Bows & Crossbows visibly nock/draw during frames 0..4 and release on frame 5;
		# Claws whip-flick on frame 2 for crisp shinobi star/knife launch!
		if weapon.attack_animation in [&"attack_bow", &"attack_crossbow", &"attack_claw_throw"]:
			_ranged_shot_token += 1
			var token: int = _ranged_shot_token
			var release_frame: float = 2.0 if weapon.attack_animation == &"attack_claw_throw" else 5.0
			var release_delay: float = (release_frame / 12.6) / maxf(anim_speed_scale, 0.25)
			var proj_spd: float = weapon.projectile_speed
			var proj_rng: float = weapon.projectile_range
			get_tree().create_timer(release_delay).timeout.connect(func() -> void:
				if not is_inside_tree() or token != _ranged_shot_token or current_hp <= 0:
					return
				var release_pos: Vector2 = global_position + Vector2(24.0 * facing, 2.0)
				_spawn_projectile_rpc.rpc(
					release_pos,
					facing,
					proj_tex_path,
					proj_spd,
					proj_rng,
					spin_deg,
					dmg,
					is_crit
				)
			)
		else:
			var spawn_pos: Vector2 = global_position + Vector2(22.0 * facing, 2.0)
			_spawn_projectile_rpc.rpc(
				spawn_pos,
				facing,
				proj_tex_path,
				weapon.projectile_speed,
				weapon.projectile_range,
				spin_deg,
				dmg,
				is_crit
			)
		return

	# --- MELEE WEAPON (RANDOM SWING OR STAB) OR PRONE BAREFIST ATTACK ---
	var is_stab: bool = (not is_prone_attack) and weapon.has_swing_and_stab and (attack_variant == "stab")
	var anim_name_str: String
	var fx_kind: String
	var variant_mult: float = 1.0

	if is_prone_attack:
		anim_name_str = "prone_attack"
		fx_kind = "stab"
	elif weapon.has_swing_and_stab:
		if is_stab:
			anim_name_str = String(weapon.stab_animation)
			fx_kind = "stab"
			variant_mult = weapon.stab_damage_mult
		else:
			anim_name_str = String(weapon.swing_animation)
			# Novice Dagger's attack_dagger already has its baked steel crescent!
			fx_kind = "none" if weapon.swing_animation == &"attack_dagger" else "swing"
			variant_mult = weapon.swing_damage_mult
	else:
		anim_name_str = String(weapon.attack_animation)
		fx_kind = "stab"

	var box_size: Vector2 = weapon.stab_box_size if is_stab else weapon.attack_box_size
	var box_offset: Vector2 = Vector2(22.0, 22.0) if is_prone_attack else (weapon.stab_box_offset if is_stab else weapon.attack_box_offset)
	var anim_speed_scale: float = get_prone_anim_speed_scale() if is_prone_attack else get_attack_anim_speed_scale()

	_play_attack_effect.rpc(
		facing,
		anim_name_str,
		fx_kind,
		box_size,
		box_offset,
		weapon.attack_effect_color,
		anim_speed_scale
	)

	var box_x: float = global_position.x + box_offset.x if facing > 0.0 else global_position.x - box_offset.x - box_size.x
	var box_y: float = global_position.y + box_offset.y
	var hit_bottom: float = maxf(box_y + box_size.y, global_position.y + _get_player_half_height())
	var hit_rect := Rect2(Vector2(box_x, box_y), Vector2(box_size.x, hit_bottom - box_y))

	var closest_enemy: Node2D = null
	var closest_dist_sq: float = INF
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not enemy is Node2D or not enemy.has_method("take_damage"):
			continue
		if hit_rect.intersects(_get_enemy_world_rect(enemy)):
			var dist_sq: float = (enemy.global_position - global_position).length_squared()
			if dist_sq < closest_dist_sq:
				closest_dist_sq = dist_sq
				closest_enemy = enemy

	if closest_enemy:
		var is_crit: bool = randf() < get_total_crit_chance()
		var stat_dmg_m: int = get_stat_damage_bonus(weapon)
		var base_dmg: int = randi_range(
			weapon.get_effective_min_damage(_level_min_damage_bonus) + stat_dmg_m,
			weapon.get_effective_max_damage(_level_max_damage_bonus) + stat_dmg_m
		)
		var dmg: int = maxi(1, int(round(float(base_dmg) * variant_mult)))
		if is_crit:
			dmg = maxi(1, int(round(dmg * 1.6)))
		closest_enemy.take_damage(dmg, is_crit, self)


@rpc("any_peer", "call_local", "reliable")
func _spawn_projectile_rpc(
	spawn_pos: Vector2,
	facing: float,
	tex_path: String,
	p_speed: float,
	p_range: float,
	p_spin: float,
	dmg: int,
	is_crit: bool
) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	if tex_path == "" or not ResourceLoader.exists(tex_path):
		return
	var tex := load(tex_path)
	if not (tex is Texture2D):
		return

	var proj := Node2D.new()
	proj.set_script(PROJECTILE_SCRIPT)
	get_tree().current_scene.add_child(proj)
	proj.setup(
		spawn_pos,
		facing,
		tex,
		p_speed,
		p_range,
		p_spin,
		dmg,
		is_crit,
		multiplayer.is_server(),
		self
	)


func take_contact_damage(amount: int, from_pos: Vector2) -> void:
	if not multiplayer.is_server():
		return

	var now: int = Time.get_ticks_msec()
	if now - _last_damaged_ms < iframe_duration_ms:
		return
	_last_damaged_ms = now

	# 1. Player Dodge check (1% base + AGI scaling -> 0 damage + i-frame)
	if randf() < get_total_dodge_chance():
		_on_dodged_effect.rpc()
		return

	# 2. Shield Block check (3% base + scales with DEF vs monster attack, capped at 20% + full i-frame!)
	var block_chance: float = get_shield_block_chance(amount)
	if block_chance > 0.0 and randf() < block_chance:
		_on_blocked_effect.rpc()
		return

	# 3. Apply Shield Defense reduction (minimum 1 damage)
	var mitigated: int = maxi(1, amount - get_total_defense())
	current_hp = maxi(0, current_hp - mitigated)
	var knock_dir: float = -1.0 if global_position.x < from_pos.x else 1.0

	if current_hp <= 0:
		_ranged_shot_token += 1
		current_hp = max_hp
		_sync_stats.rpc(level, current_hp, max_hp, current_exp, exp_to_next)
		_respawn_client.rpc_id(get_multiplayer_authority(), Vector2(0.0, 100.0))
		return

	_sync_stats.rpc(level, current_hp, max_hp, current_exp, exp_to_next)
	_on_damaged_effect.rpc(mitigated, knock_dir)


@rpc("any_peer", "call_local", "reliable")
func _on_blocked_effect() -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	_shield_guard_until_ms = Time.get_ticks_msec() + 700
	_update_held_shield()
	_spawn_floating_notice("BLOCK!", Color(0.45, 0.88, 1.0))
	_play_iframe_blink()


@rpc("any_peer", "call_local", "reliable")
func _on_dodged_effect() -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	_spawn_floating_notice("MISS!", Color(0.85, 0.95, 1.0))
	_play_iframe_blink()


@rpc("any_peer", "call_local", "reliable")
func _on_damaged_effect(amount: int, knock_dir: float) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return

	_ranged_shot_token += 1
	if is_multiplayer_authority():
		_stop_climbing()
		_is_prone = false
		_is_attacking = false
		_is_prone_attacking = false
		_is_landing = false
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
		_is_prone = false
		_is_attacking = false
		_is_prone_attacking = false
		_is_landing = false
		_was_on_floor = false
		_knockback_timer = 0.0
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0
		_ladder_regrab_timer = 0.0
		velocity = Vector2.ZERO
		global_position = spawn_pos
		_set_animation(&"idle", false)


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
	label.add_theme_color_override("font_color", Color(0.95, 0.2, 0.85))
	label.z_index = 110

	get_tree().current_scene.add_child(label)
	label.global_position = global_position + Vector2(-12.0, -52.0)

	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "global_position:y", label.global_position.y - 38.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.25).set_delay(0.3)
	tween.chain().tween_callback(label.queue_free)


func _spawn_floating_notice(msg: String, color: Color) -> void:
	var label := Label.new()
	label.text = msg
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_color_override("font_color", color)
	label.z_index = 115

	get_tree().current_scene.add_child(label)
	label.global_position = global_position + Vector2(-46.0, -58.0)

	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "global_position:y", label.global_position.y - 30.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.3).set_delay(0.4)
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
		stat_points += 5
		_level_min_damage_bonus += 2
		_level_max_damage_bonus += 3
		_on_weapon_updated()
		leveled_up = true

	_sync_stats.rpc(level, current_hp, max_hp, current_exp, exp_to_next)
	if leveled_up:
		_sync_attributes.rpc(stat_points, stat_str, stat_dex, stat_int, stat_luk, stat_agi, stat_vit)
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
func _play_attack_effect(
	facing: float,
	attack_anim: String = "attack",
	fx_kind: String = "swing",
	box_size: Vector2 = Vector2(22.0, 8.0),
	box_offset: Vector2 = Vector2(18.0, -3.0),
	effect_color: Color = Color(0.9, 0.96, 1.0, 0.9),
	anim_speed_scale: float = 1.0
) -> void:
	var anim_name := StringName(attack_anim)
	if not is_multiplayer_authority() and sprite and sprite.sprite_frames:
		var play_anim: StringName = anim_name if sprite.sprite_frames.has_animation(anim_name) else &"attack"
		sprite.flip_h = facing < 0.0
		sprite.speed_scale = anim_speed_scale
		sprite.stop()
		sprite.play(play_anim)
		_update_held_gear()

	if fx_kind == "none":
		return

	# Crisp pixel-art curved SWING crescent or sharp STAB thrust streak (sized to the exact weapon swing/stab reach!)
	var fx_spr := Sprite2D.new()
	fx_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx_spr.flip_h = facing < 0.0
	fx_spr.modulate = effect_color
	fx_spr.z_index = 15

	var center_x: float = (box_offset.x + box_size.x * 0.5) * facing
	var center_y: float = box_offset.y + box_size.y * 0.5
	fx_spr.position = Vector2(center_x, center_y)

	var effect_duration: float = clampf(0.18 / maxf(anim_speed_scale, 0.35), 0.08, 0.46)
	if fx_kind == "swing":
		fx_spr.texture = FX_SWING_ARC
		var tex_sz: Vector2 = FX_SWING_ARC.get_size()
		fx_spr.scale = Vector2(box_size.x / tex_sz.x, maxf(box_size.y, 24.0) / tex_sz.y)
		fx_spr.rotation_degrees = -22.0 * facing
		add_child(fx_spr)
		var tw := fx_spr.create_tween()
		tw.set_parallel(true)
		tw.tween_property(fx_spr, "rotation_degrees", 18.0 * facing, effect_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(fx_spr, "modulate:a", 0.0, effect_duration * 0.65).set_delay(effect_duration * 0.35)
		tw.chain().tween_callback(fx_spr.queue_free)
	else:
		fx_spr.texture = FX_STAB_STREAK
		var tex_sz: Vector2 = FX_STAB_STREAK.get_size()
		fx_spr.scale = Vector2(box_size.x / tex_sz.x, maxf(box_size.y, 10.0) / tex_sz.y)
		fx_spr.position.x -= 6.0 * facing
		add_child(fx_spr)
		var tw := fx_spr.create_tween()
		tw.set_parallel(true)
		tw.tween_property(fx_spr, "position:x", center_x + 4.0 * facing, effect_duration * 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(fx_spr, "modulate:a", 0.0, effect_duration * 0.55).set_delay(effect_duration * 0.4)
		tw.chain().tween_callback(fx_spr.queue_free)
