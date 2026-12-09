extends CharacterBody2D

## MapleStory-style physical ground loot drop!
## Spawned on the dedicated server when an enemy is defeated, replicated via LootSpawner.
## Players pick up nearby drops by pressing 'Z' (rebindable 'pickup' keybind).

@export var item_resource_path: String = "res://resources/items/jellopy.tres":
	set(v):
		item_resource_path = v
		if is_node_ready():
			_refresh_visual()

@export var quantity: int = 1:
	set(v):
		quantity = maxi(1, v)
		if is_node_ready():
			_refresh_visual()

var gravity: float = 980.0
var _bob_time: float = 0.0
var _despawn_timer: float = 60.0
var _is_collected: bool = false
var _base_sprite_y: float = -12.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var name_label: Label = $NameLabel


func _ready() -> void:
	add_to_group("loot_drops")
	floor_snap_length = 8.0
	_refresh_visual()
	SoundManager.play("loot_drop", -4.0, 0.08)

	if multiplayer.is_server():
		# Pop up into a clean MapleStory arc when dropped!
		velocity = Vector2(randf_range(-70.0, 70.0), randf_range(-250.0, -195.0))
	else:
		set_physics_process(false)


func _refresh_visual() -> void:
	if not is_node_ready():
		return
	if item_resource_path == "" or not ResourceLoader.exists(item_resource_path):
		return
	var res := load(item_resource_path)
	if res is ItemData:
		var it := res as ItemData
		if sprite:
			sprite.texture = it.icon
		if name_label:
			name_label.text = ("%s x%d" % [it.item_name, quantity]) if quantity > 1 else it.item_name
	elif res is AmmoData:
		var am := res as AmmoData
		if sprite:
			sprite.texture = am.icon
		if name_label:
			name_label.text = ("%s x%d" % [am.ammo_name, quantity]) if quantity > 1 else am.ammo_name
	elif res is WeaponData:
		var w := res as WeaponData
		if sprite:
			sprite.texture = w.icon
		if name_label:
			name_label.text = w.weapon_name
	elif res is ShieldData:
		var s := res as ShieldData
		if sprite:
			sprite.texture = s.icon
		if name_label:
			name_label.text = s.shield_name
	elif res is ArmorData:
		var ar := res as ArmorData
		if sprite:
			sprite.texture = ar.icon
		if name_label:
			name_label.text = ar.armor_name


func _physics_process(delta: float) -> void:
	if _is_collected:
		return
	_despawn_timer -= delta
	if _despawn_timer <= 0.0:
		queue_free()
		return

	if not is_on_floor():
		velocity.y = minf(velocity.y + gravity * delta, 560.0)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 620.0 * delta)
	move_and_slide()


func _process(delta: float) -> void:
	if _is_collected or not sprite:
		return
	_bob_time += delta
	sprite.position.y = _base_sprite_y + sin(_bob_time * 4.2) * 3.0


func try_collect(picker: Node2D) -> bool:
	if not multiplayer.is_server() or _is_collected:
		return false
	if item_resource_path == "" or not ResourceLoader.exists(item_resource_path):
		return false
	if not picker or not picker.has_method("server_give_item"):
		return false

	var added: bool = picker.server_give_item(item_resource_path, quantity)
	if not added:
		return false

	_is_collected = true
	var item_label: String = name_label.text if name_label else "Item"
	_play_pickup_effect.rpc(picker.global_position, item_label)
	# Remove cleanly after short swoop visual
	get_tree().create_timer(0.22).timeout.connect(func():
		if is_instance_valid(self):
			queue_free()
	)
	return true


@rpc("any_peer", "call_local", "reliable")
func _play_pickup_effect(target_pos: Vector2, item_label: String) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	SoundManager.play("loot_pickup", -1.0, 0.05)
	_is_collected = true
	if name_label:
		name_label.visible = false

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "global_position", target_pos + Vector2(0.0, -18.0), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "modulate:a", 0.0, 0.18)

	# Floating classic MapleStory pickup text
	var lbl := Label.new()
	lbl.text = "+ %s" % item_label
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_color_override("font_color", Color(0.95, 0.98, 0.62))
	lbl.z_index = 112
	get_tree().current_scene.add_child(lbl)
	lbl.global_position = target_pos + Vector2(-42.0, -60.0)

	var ltw := lbl.create_tween()
	ltw.set_parallel(true)
	ltw.tween_property(lbl, "global_position:y", lbl.global_position.y - 34.0, 0.68).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	ltw.tween_property(lbl, "modulate:a", 0.0, 0.28).set_delay(0.4)
	ltw.chain().tween_callback(lbl.queue_free)
