@tool
extends Node2D

## Editor-friendly Payon Cave decorative prop & glowing lantern / portal piece!
## Position the node's origin right on the floor (or ceiling for Hanging Lantern / Stalactite).

const PROP_TEXTURES: Array = [
	preload("res://sprites/payon_ant/prop_payon_arch.png"),       # 0: Payon Arch
	preload("res://sprites/payon_ant/prop_exit_portal.png"),      # 1: Exit Portal
	preload("res://sprites/payon_ant/prop_tunnel_moss.png"),      # 2: Mossy Tunnel
	preload("res://sprites/payon_ant/prop_stone_lantern.png"),    # 3: Stone Lantern
	preload("res://sprites/payon_ant/prop_hanging_lantern.png"),  # 4: Hanging Lantern
	preload("res://sprites/payon_ant/prop_shrine_tablet.png"),    # 5: Rune Tablet
	preload("res://sprites/payon_ant/prop_mushrooms.png"),        # 6: Cave Mushrooms
	preload("res://sprites/payon_ant/prop_stalactite_slate.png"), # 7: Stalactite
	preload("res://sprites/payon_ant/prop_boulder_payon.png"),    # 8: Boulder
	preload("res://sprites/payon_ant/prop_timber_pillar.png"),    # 9: Timber Pillar
	preload("res://sprites/beach/prop_palm_tree.png"),            # 10: Palm Tree
	preload("res://sprites/beach/prop_beach_umbrella.png"),       # 11: Beach Umbrella
	preload("res://sprites/beach/prop_tiki_torch.png"),           # 12: Tiki Torch
	preload("res://sprites/beach/prop_cave_portal.png"),          # 13: Cave Entrance Portal
	preload("res://sprites/beach/prop_signpost.png"),             # 14: Beach Signpost
	preload("res://sprites/beach/prop_surfboard.png"),            # 15: Surfboard
	preload("res://sprites/beach/prop_shells.png"),               # 16: Driftwood & Shells
	preload("res://sprites/beach/prop_market_stall.png"),         # 17: Market Stall
	preload("res://sprites/beach/prop_crates.png"),               # 18: Crates & Barrel
	preload("res://sprites/beach/prop_beach_flora.png"),          # 19: Coastal Hibiscus
]

@export_enum(
	"Payon Arch", "Exit Portal", "Mossy Tunnel", "Stone Lantern",
	"Hanging Lantern", "Rune Tablet", "Cave Mushrooms", "Stalactite",
	"Boulder", "Timber Pillar",
	"Palm Tree", "Beach Umbrella", "Tiki Torch", "Cave Entrance Portal",
	"Beach Signpost", "Surfboard", "Driftwood & Shells", "Market Stall",
	"Crates & Barrel", "Coastal Hibiscus"
) var prop_kind: int = 0:
	set(v):
		prop_kind = v
		_rebuild()

@export_range(0.5, 3.5, 0.05) var prop_scale: float = 1.5:
	set(v):
		prop_scale = maxf(0.5, v)
		_rebuild()

@export var flip_h: bool = false:
	set(v):
		flip_h = v
		_rebuild()

var _phase: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	_phase = fmod(absf(position.x) * 0.017 + absf(position.y) * 0.023, TAU)
	_rebuild()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var glow := get_node_or_null("GlowHalo") as Polygon2D
	if not glow or not glow.visible:
		return
	_time += delta
	var pulse: float = 0.90 + 0.10 * sin(_time * 5.2 + _phase) + 0.04 * cos(_time * 10.0 + _phase * 1.4)
	glow.scale = Vector2(pulse, pulse)


func _rebuild() -> void:
	if not is_node_ready():
		return
	var spr := get_node_or_null("Sprite2D") as Sprite2D
	var glow := get_node_or_null("GlowHalo") as Polygon2D
	if not spr:
		return

	var idx: int = clampi(prop_kind, 0, PROP_TEXTURES.size() - 1)
	var tex: Texture2D = PROP_TEXTURES[idx]
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.flip_h = flip_h
	spr.scale = Vector2(prop_scale, prop_scale)

	var h: float = float(tex.get_height()) * prop_scale
	# Ceiling-anchored props (Hanging Lantern = 4, Stalactite = 7) hang DOWN from y=0; all others rest ON y=0!
	if idx == 4 or idx == 7:
		spr.position = Vector2(0.0, h * 0.5 - 3.0)
	else:
		spr.position = Vector2(0.0, -h * 0.5 + 2.0)

	if glow:
		if idx in [1, 3, 4, 12, 13]:
			glow.visible = true
			var rad: float = 84.0 if idx in [1, 13] else (68.0 if idx == 3 else (56.0 if idx == 12 else 58.0))
			var pts := PackedVector2Array()
			for k in range(16):
				var ang: float = TAU * float(k) / 16.0
				pts.append(Vector2(cos(ang) * rad, sin(ang) * rad))
			glow.polygon = pts
			if idx in [1, 13]:
				glow.color = Color(1.0, 0.90, 0.52, 0.22)
				glow.position = Vector2(0.0, -h * 0.44)
			elif idx == 3:
				glow.color = Color(1.0, 0.72, 0.28, 0.20)
				glow.position = Vector2(0.0, -h * 0.56)
			elif idx == 12:
				glow.color = Color(1.0, 0.62, 0.20, 0.22)
				glow.position = Vector2(0.0, -h * 0.78)
			else:
				glow.color = Color(1.0, 0.56, 0.22, 0.19)
				glow.position = Vector2(0.0, h * 0.52)
		else:
			glow.visible = false
