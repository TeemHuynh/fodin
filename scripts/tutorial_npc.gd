@tool
extends Area2D

## Editor-friendly interactive Tutorial NPC!
## Displays animated pixel sprite, nameplate, bouncing MapleStory quest marker (! / ?),
## and '[Up] Talk' prompt when a player stands nearby. Also supports clicking to talk!

@export var npc_id: String = "sera":
	set(v):
		npc_id = v
		_rebuild()

@export var npc_name: String = "Instructor Sera":
	set(v):
		npc_name = v
		_rebuild()

@export var npc_title: String = "Movement & Controls":
	set(v):
		npc_title = v
		_rebuild()

@export_file("*.png") var sprite_sheet_path: String = "res://sprites/npcs/npc_sera.png":
	set(v):
		sprite_sheet_path = v
		_rebuild()

@export var flip_h: bool = false:
	set(v):
		flip_h = v
		_rebuild()

## Set true on any merchant NPC to automatically assign full Dynamic Pricing,
## exact-quantity purchasing, and 30-45 minute market resets!
@export var is_vendor: bool = false:
	set(v):
		is_vendor = v
		_rebuild()

@export_range(1.0, 3.0, 0.05) var sprite_scale: float = 1.55:
	set(v):
		sprite_scale = maxf(1.0, v)
		_rebuild()

var _bob_time: float = 0.0
var _local_player: Node = null
var _is_local_overlapping: bool = false
var _marker_base_y: float = -104.0


func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group("tutorial_npcs")
		body_entered.connect(_on_body_entered)
		body_exited.connect(_on_body_exited)
	_rebuild()


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var mpos: Vector2 = get_global_mouse_position()
		var hit_rect := Rect2(global_position + Vector2(-42.0, -98.0), Vector2(84.0, 106.0))
		if hit_rect.has_point(mpos):
			var lp := _find_local_player()
			if lp and lp.has_method("open_npc_dialogue"):
				lp.open_npc_dialogue(npc_id, is_vendor or npc_id == "mira")
				get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_bob_time += delta
	_sync_proximity_overlap()
	_update_quest_marker()


func _sync_proximity_overlap() -> void:
	var lp := _find_local_player() as Node2D
	if not lp or not is_instance_valid(lp):
		_is_local_overlapping = false
		return
	var diff: Vector2 = lp.global_position - global_position
	var near: bool = absf(diff.x) <= 64.0 and diff.y >= -88.0 and diff.y <= 32.0
	if near != _is_local_overlapping:
		_is_local_overlapping = near
		if lp.has_method("set_npc_overlap"):
			lp.set_npc_overlap(self, near)


func _rebuild() -> void:
	if not is_node_ready():
		return

	var spr := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	var name_lbl := get_node_or_null("Nameplate/NameLabel") as Label
	var title_lbl := get_node_or_null("Nameplate/TitleLabel") as Label
	var prompt_lbl := get_node_or_null("TalkPrompt") as Label

	if spr and sprite_sheet_path != "" and ResourceLoader.exists(sprite_sheet_path):
		var tex := load(sprite_sheet_path) as Texture2D
		if tex:
			var frames := SpriteFrames.new()
			frames.add_animation(&"idle")
			frames.set_animation_loop(&"idle", true)
			frames.set_animation_speed(&"idle", 4.5)
			var fw: int = int(tex.get_width() / 4)
			var fh: int = int(tex.get_height())
			for i in range(4):
				var atlas := AtlasTexture.new()
				atlas.atlas = tex
				atlas.region = Rect2(i * fw, 0, fw, fh)
				frames.add_frame(&"idle", atlas)
			spr.sprite_frames = frames
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			spr.scale = Vector2(sprite_scale, sprite_scale)
			spr.flip_h = flip_h
			spr.position = Vector2(0.0, -(float(fh) * sprite_scale) * 0.5 + 2.0)
			spr.play(&"idle")
			_marker_base_y = -(float(fh) * sprite_scale) - 30.0

	if name_lbl:
		name_lbl.text = npc_name
	if title_lbl:
		title_lbl.text = "<%s>" % npc_title
	if prompt_lbl:
		prompt_lbl.visible = false


func _find_local_player() -> Node:
	if _local_player != null and is_instance_valid(_local_player):
		return _local_player
	for p in get_tree().get_nodes_in_group("players"):
		if p.is_multiplayer_authority():
			_local_player = p
			return p
	return null


func _update_quest_marker() -> void:
	var marker := get_node_or_null("QuestMarker") as Label
	var prompt := get_node_or_null("TalkPrompt") as Label
	var vendor_flag: bool = is_vendor or npc_id == "mira"
	if prompt:
		prompt.visible = _is_local_overlapping
		if _is_local_overlapping:
			var up_key: String = KeybindManager.get_key_name("move_up")
			prompt.text = ("[%s] Shop" % up_key) if vendor_flag else ("[%s] Talk" % up_key)

	if not marker:
		return

	if vendor_flag:
		var bob_m: float = sin(_bob_time * 4.2) * 3.5
		marker.position.y = _marker_base_y + bob_m
		marker.visible = true
		marker.text = "SHOP"
		marker.add_theme_font_size_override("font_size", 13)
		marker.add_theme_color_override("font_color", Color(1.0, 0.88, 0.32))
		return

	var lp := _find_local_player()
	if not lp:
		marker.visible = false
		return

	var status: Dictionary = QuestData.get_npc_quest_status(
		npc_id,
		lp.get("active_quests"),
		lp.get("completed_quests"),
		lp.get("quest_progress")
	)
	var st: String = str(status.get("state", "none"))
	var bob: float = sin(_bob_time * 5.2) * 4.5
	marker.position.y = _marker_base_y + bob

	if st == "available":
		marker.visible = true
		marker.text = "!"
		marker.add_theme_color_override("font_color", Color(1.0, 0.88, 0.16))
	elif st == "turnin":
		marker.visible = true
		marker.text = "?"
		marker.add_theme_color_override("font_color", Color(1.0, 0.88, 0.16))
	elif st == "in_progress":
		marker.visible = true
		marker.text = "?"
		marker.add_theme_color_override("font_color", Color(0.74, 0.78, 0.86))
	else:
		marker.visible = false


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("players") and body.has_method("set_npc_overlap"):
		body.set_npc_overlap(self, true)
		if body.is_multiplayer_authority():
			_local_player = body
			_is_local_overlapping = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("players") and body.has_method("set_npc_overlap"):
		body.set_npc_overlap(self, false)
		if body.is_multiplayer_authority():
			_is_local_overlapping = false
