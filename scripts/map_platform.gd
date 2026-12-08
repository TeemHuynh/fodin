@tool
extends StaticBody2D

## Editor-friendly Payon Cave terrain piece!
## Drag into world_map.tscn and adjust style, width, one_way, and is_spawn_surface in the Inspector.

const TEX_JAGGED = preload("res://sprites/payon_ant/platform_jagged.png")
const TEX_BRIDGE = preload("res://sprites/payon_ant/platform_payon.png")
const TEX_GROUND = preload("res://sprites/payon_ant/ground_payon.png")
const TEX_SLOPE_UP = preload("res://sprites/payon_ant/platform_slope_up.png")
const TEX_SLOPE_DOWN = preload("res://sprites/payon_ant/platform_slope_down.png")

const TEX_BEACH_SAND = preload("res://sprites/beach/platform_beach_sand.png")
const TEX_BEACH_DOCK = preload("res://sprites/beach/platform_beach_dock.png")
const TEX_BEACH_GROUND = preload("res://sprites/beach/ground_beach_sand.png")
const TEX_BEACH_SLOPE_UP = preload("res://sprites/beach/slope_beach_up.png")
const TEX_BEACH_SLOPE_DOWN = preload("res://sprites/beach/slope_beach_down.png")

@export_enum(
	"Jagged Rock", "Stone Bridge", "Ground Floor", "Slope Up", "Slope Down",
	"Beach Sand Ledge", "Beach Wooden Dock", "Beach Ground", "Beach Slope Up", "Beach Slope Down"
) var style: int = 0:
	set(v):
		style = v
		_rebuild()

@export_range(64.0, 3000.0, 8.0) var platform_width: float = 280.0:
	set(v):
		platform_width = maxf(64.0, v)
		_rebuild()

@export var one_way: bool = true:
	set(v):
		one_way = v
		_rebuild()

@export var is_spawn_surface: bool = true:
	set(v):
		is_spawn_surface = v
		_sync_spawn_group()

@export_range(0.5, 3.0, 0.05) var visual_scale: float = 1.5:
	set(v):
		visual_scale = maxf(0.5, v)
		_rebuild()


func _ready() -> void:
	_rebuild()
	_sync_spawn_group()


func _sync_spawn_group() -> void:
	if Engine.is_editor_hint():
		return
	var can_spawn: bool = is_spawn_surface and style in [0, 1, 2, 5, 6, 7]
	if can_spawn and not is_in_group("spawn_surfaces"):
		add_to_group("spawn_surfaces")
	elif not can_spawn and is_in_group("spawn_surfaces"):
		remove_from_group("spawn_surfaces")


func _rebuild() -> void:
	if not is_node_ready():
		return

	var col_rect := get_node_or_null("CollisionShape2D") as CollisionShape2D
	var col_poly := get_node_or_null("CollisionPolygon2D") as CollisionPolygon2D
	var spr := get_node_or_null("Sprite2D") as Sprite2D
	var apron := get_node_or_null("BedrockApron") as ColorRect
	if not col_rect or not col_poly or not spr:
		return

	var is_beach: bool = style >= 5
	var base_style: int = style - 5 if is_beach else style

	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2(visual_scale, visual_scale)
	if apron:
		apron.color = Color(0.30, 0.20, 0.12, 1.0) if is_beach else Color(0.09, 0.12, 0.17, 1.0)

	if base_style == 3 or base_style == 4:
		# Walkable slope (rises/falls 24px * visual_scale across 96px * visual_scale!)
		var is_up: bool = (base_style == 3)
		var tex: Texture2D
		if is_beach:
			tex = TEX_BEACH_SLOPE_UP if is_up else TEX_BEACH_SLOPE_DOWN
		else:
			tex = TEX_SLOPE_UP if is_up else TEX_SLOPE_DOWN
		var w: float = float(tex.get_width()) * visual_scale
		var h: float = float(tex.get_height()) * visual_scale
		var rise: float = 24.0 * visual_scale
		var thick: float = 22.0 * visual_scale

		spr.texture = tex
		spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
		spr.region_enabled = false
		spr.position = Vector2(0.0, h * 0.5 - 2.0 * visual_scale)
		if apron:
			apron.visible = not one_way
			if apron.visible:
				apron.position = Vector2(-w * 0.5 - 2.0, rise + 8.0)
				apron.size = Vector2(w + 4.0, 420.0)

		col_rect.disabled = true
		col_poly.disabled = false
		col_poly.one_way_collision = one_way
		var hw: float = w * 0.5
		# Slight 10px flat entry/exit transition lips prevent snagging at slope-to-floor seams!
		var lip: float = 10.0
		if is_up:
			col_poly.polygon = PackedVector2Array([
				Vector2(-hw - lip, rise),
				Vector2(-hw, rise),
				Vector2( hw, 0.0),
				Vector2( hw + lip, 0.0),
				Vector2( hw + lip, thick),
				Vector2(-hw - lip, rise + thick),
			])
		else:
			col_poly.polygon = PackedVector2Array([
				Vector2(-hw - lip, 0.0),
				Vector2(-hw, 0.0),
				Vector2( hw, rise),
				Vector2( hw + lip, rise),
				Vector2( hw + lip, rise + thick),
				Vector2(-hw - lip, thick),
			])
	else:
		# Horizontal platform: Ledge (0), Bridge/Dock (1), or deep Ground Floor (2)
		var tex: Texture2D
		var col_h: float = 20.0
		if is_beach:
			tex = TEX_BEACH_SAND
			if base_style == 1:
				tex = TEX_BEACH_DOCK
			elif base_style == 2:
				tex = TEX_BEACH_GROUND
				col_h = 40.0
		else:
			tex = TEX_JAGGED
			if base_style == 1:
				tex = TEX_BRIDGE
			elif base_style == 2:
				tex = TEX_GROUND
				col_h = 40.0

		var tex_h: float = float(tex.get_height())
		spr.texture = tex
		spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		spr.region_enabled = true
		spr.region_rect = Rect2(0.0, 0.0, platform_width / visual_scale, tex_h)
		spr.position = Vector2(0.0, (tex_h * visual_scale) * 0.5)

		if apron:
			apron.visible = (base_style == 2)
			if base_style == 2:
				apron.position = Vector2(-platform_width * 0.5 - 8.0, tex_h * visual_scale - 4.0)
				apron.size = Vector2(platform_width + 16.0, 380.0)

		col_poly.disabled = true
		col_rect.disabled = false
		var rect_shape := RectangleShape2D.new()
		rect_shape.size = Vector2(platform_width, col_h)
		col_rect.shape = rect_shape
		col_rect.position = Vector2(0.0, col_h * 0.5)
		col_rect.one_way_collision = one_way and (base_style != 2)
