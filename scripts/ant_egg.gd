extends CharacterBody2D

signal hatched(egg_pos: Vector2)

@export var max_hp: int = 21
@export var current_hp: int = 21
## High shell defense that absorbs incoming damage (minimum 1 damage per hit).
@export var defense: int = 2
@export var exp_reward: int = 20

@export_group("Hatching")
@export var hatch_time_min: float = 18.0
@export var hatch_time_max: float = 30.0
@export var hatch_warning_seconds: float = 4.5

var synced_anim: String = "idle":
	set(value):
		if synced_anim == value:
			return
		synced_anim = value
		if is_node_ready():
			_apply_animation()

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")
var _hatch_timer: float = 24.0
var _is_hurt_anim: bool = false
var _has_hatched: bool = false


func _ready() -> void:
	add_to_group("enemies")
	current_hp = max_hp
	if sprite:
		sprite.animation_finished.connect(_on_sprite_animation_finished)
		_apply_animation()

	if not multiplayer.is_server():
		set_physics_process(false)
		return

	_hatch_timer = randf_range(hatch_time_min, hatch_time_max)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta
	velocity.x = 0.0
	move_and_slide()

	if _has_hatched or current_hp <= 0:
		return

	_hatch_timer -= delta
	if _hatch_timer <= 0.0:
		_has_hatched = true
		_show_hatch_effect.rpc()
		hatched.emit(global_position)
		queue_free()
		return

	if not _is_hurt_anim:
		if _hatch_timer <= hatch_warning_seconds:
			synced_anim = "hatching"
		else:
			synced_anim = "idle"


func _apply_animation() -> void:
	if not sprite or not sprite.sprite_frames:
		return
	var anim_name := StringName(synced_anim)
	if not sprite.sprite_frames.has_animation(anim_name):
		anim_name = &"idle"
	if sprite.animation != anim_name:
		sprite.play(anim_name)


func _on_sprite_animation_finished() -> void:
	if sprite and sprite.animation == &"hurt":
		_is_hurt_anim = false
		if multiplayer.is_server():
			synced_anim = "hatching" if _hatch_timer <= hatch_warning_seconds else "idle"
		else:
			_apply_animation()


func take_damage(amount: int, is_crit: bool, attacker: Node2D = null) -> void:
	if not multiplayer.is_server() or current_hp <= 0 or _has_hatched:
		return

	# High shell defense reduces incoming damage (minimum 1 damage)
	var mitigated: int = maxi(1, amount - defense)
	current_hp = maxi(0, current_hp - mitigated)

	_is_hurt_anim = true
	synced_anim = "hurt"
	_show_hit_effect.rpc(mitigated, is_crit, current_hp <= 0)

	if current_hp <= 0:
		if attacker:
			if attacker.has_method("grant_exp"):
				attacker.grant_exp(exp_reward)
			if attacker.has_method("notify_enemy_defeated"):
				attacker.notify_enemy_defeated("ant_egg")
		_drop_loot()
		queue_free()


func _drop_loot() -> void:
	var wm := get_tree().current_scene
	if not wm or not wm.has_method("spawn_loot_drop"):
		return
	var dropped_any: bool = false
	var table: Array = [
		["res://resources/items/cracked_eggshell.tres", 0.80],
		["res://resources/items/amber_yolk.tres", 0.38],
		["res://resources/items/chitin_shell.tres", 0.18],
	]
	for entry in table:
		if randf() < float(entry[1]):
			wm.spawn_loot_drop(global_position, str(entry[0]), 1)
			dropped_any = true
	if not dropped_any:
		wm.spawn_loot_drop(global_position, "res://resources/items/cracked_eggshell.tres", 1)


@rpc("any_peer", "call_local", "reliable")
func _show_hit_effect(amount: int, is_crit: bool, was_killed: bool = false) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	SoundManager.play("crit" if is_crit else "hit", -1.0, 0.06)
	if was_killed:
		SoundManager.play("mob_defeat", -1.0, 0.05)

	if sprite:
		if sprite.sprite_frames and sprite.sprite_frames.has_animation(&"hurt"):
			sprite.stop()
			sprite.play(&"hurt")
		sprite.modulate = Color(1.8, 1.8, 1.8, 1.0)
		var flash := sprite.create_tween()
		flash.tween_property(sprite, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.14)

	var label := Label.new()
	label.text = "%d!" % amount if is_crit else str(amount)
	label.add_theme_font_size_override("font_size", 24 if is_crit else 19)
	label.add_theme_constant_override("outline_size", 5)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_color_override("font_color", Color(1.0, 0.38, 0.15) if is_crit else Color(0.88, 0.92, 1.0))
	label.z_index = 100

	get_tree().current_scene.add_child(label)
	label.global_position = global_position + Vector2(-14.0, -44.0)

	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "global_position:y", label.global_position.y - 42.0, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.3).set_delay(0.42)
	tween.chain().tween_callback(label.queue_free)


@rpc("any_peer", "call_local", "reliable")
func _show_hatch_effect() -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return

	var label := Label.new()
	label.text = "HATCHED!"
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_constant_override("outline_size", 5)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.28))
	label.z_index = 105

	get_tree().current_scene.add_child(label)
	label.global_position = global_position + Vector2(-36.0, -46.0)

	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "global_position:y", label.global_position.y - 36.0, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.35).set_delay(0.5)
	tween.chain().tween_callback(label.queue_free)
