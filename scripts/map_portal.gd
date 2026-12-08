@tool
extends Area2D

## Editor-friendly classic MapleStory-style Golden & White Animated Map Portal!
## Stand inside the glowing vortex and press Up to travel seamlessly between zones.

const PORTAL_SHEET = preload("res://sprites/portal_golden_ms.png")

@export var portal_label: String = "Enter Payon Ant Tunnel I"
@export var target_zone_name: String = "PayonAntTunnel"
@export var target_spawn_pos: Vector2 = Vector2(3960.0, 70.0)
@export var is_exit_portal: bool = true
@export_range(0.8, 3.0, 0.05) var portal_scale: float = 1.75:
	set(v):
		portal_scale = maxf(0.8, v)
		_rebuild_visuals()

var _is_local_overlapping: bool = false
var _local_player: Node2D = null
var _pulse_time: float = 0.0


func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group("map_portals")
		body_entered.connect(_on_body_entered)
		body_exited.connect(_on_body_exited)
	_rebuild_visuals()
	var lbl := get_node_or_null("PromptLabel") as Label
	if lbl:
		lbl.visible = Engine.is_editor_hint()
		lbl.text = "[Up] %s" % portal_label


func _rebuild_visuals() -> void:
	if not is_node_ready():
		return
	var spr := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if spr and PORTAL_SHEET:
		var frames := SpriteFrames.new()
		frames.add_animation(&"shimmer")
		frames.set_animation_loop(&"shimmer", true)
		frames.set_animation_speed(&"shimmer", 10.0)
		var fw: int = int(PORTAL_SHEET.get_width() / 8)
		var fh: int = int(PORTAL_SHEET.get_height())
		for i in range(8):
			var atlas := AtlasTexture.new()
			atlas.atlas = PORTAL_SHEET
			atlas.region = Rect2(i * fw, 0, fw, fh)
			frames.add_frame(&"shimmer", atlas)
		spr.sprite_frames = frames
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.scale = Vector2(portal_scale, portal_scale)
		# Align the glowing ground ring (y=83 in 96px frame) cleanly right onto y=0!
		spr.position = Vector2(0.0, -(83.0 - fh * 0.5) * portal_scale)
		spr.play(&"shimmer")

	var glow := get_node_or_null("GlowHalo") as Polygon2D
	if glow:
		var pts := PackedVector2Array()
		var rx: float = 42.0 * portal_scale
		var ry: float = 56.0 * portal_scale
		for k in range(20):
			var ang: float = TAU * float(k) / 20.0
			pts.append(Vector2(cos(ang) * rx, sin(ang) * ry))
		glow.polygon = pts
		glow.position = Vector2(0.0, -40.0 * portal_scale)
		glow.color = Color(1.0, 0.92, 0.62, 0.16)


func _find_local_player() -> Node2D:
	if _local_player != null and is_instance_valid(_local_player):
		return _local_player
	for p in get_tree().get_nodes_in_group("players"):
		if p is Node2D and p.is_multiplayer_authority():
			_local_player = p
			return p
	return null


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_pulse_time += delta
	var glow := get_node_or_null("GlowHalo") as Polygon2D
	if glow:
		var s: float = 0.94 + 0.08 * sin(_pulse_time * 4.2)
		glow.scale = Vector2(s, s)

	# Rock-solid proximity sync alongside Area2D signals
	var lp := _find_local_player()
	if lp and is_instance_valid(lp):
		var diff: Vector2 = lp.global_position - global_position
		var near: bool = absf(diff.x) <= 56.0 and diff.y >= -104.0 and diff.y <= 32.0
		if near != _is_local_overlapping:
			_is_local_overlapping = near
			if lp.has_method("set_portal_overlap"):
				lp.set_portal_overlap(self, near)

	var lbl := get_node_or_null("PromptLabel") as Label
	if lbl:
		lbl.visible = _is_local_overlapping
		if _is_local_overlapping:
			var up_key: String = KeybindManager.get_key_name("move_up")
			lbl.text = "[%s] %s" % [up_key, portal_label]


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("players") and body.has_method("set_portal_overlap"):
		body.set_portal_overlap(self, true)
		if body.is_multiplayer_authority():
			_local_player = body
			_is_local_overlapping = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("players") and body.has_method("set_portal_overlap"):
		body.set_portal_overlap(self, false)
		if body.is_multiplayer_authority():
			_is_local_overlapping = false
