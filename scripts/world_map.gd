extends Node2D

signal market_updated

## Multi-Zone World Map Controller
## Hosts both Sunshore Beach (Tutorial Zone at x=0) and Payon Ant Tunnel I (at x=5000)
## simultaneously on the same dedicated server so players can explore independently!
## Every zone keeps its own editor-friendly MapLayout/ under Zones/<ZoneName>/!

const TEX_WALL = preload("res://sprites/payon_ant/wall_payon.png")
const TEX_STALACTITE = preload("res://sprites/payon_ant/prop_stalactite_slate.png")
const TEX_TIMBER_PILLAR = preload("res://sprites/payon_ant/prop_timber_pillar.png")
const TEX_BG_PAYON = preload("res://sprites/payon_ant/bg_payon_cave.png")
const TEX_BG_BEACH = preload("res://sprites/beach/bg_beach_sky.png")
const TEX_BG_BEACH_MID = preload("res://sprites/beach/bg_beach_mid.png")

const BASE_ZONE_CONFIG: Dictionary = {
	"SunshoreBeach": {
		"region_name": "Tutorial Island",
		"map_display_name": "Sunshore Island",
		"biome": "coastal",
		"origin_x": 0.0,
		"left_wall_x": -1740.0,
		"right_wall_x": 1740.0,
		"ceiling_y": -480.0,
		"max_ants": 0,
		"max_total_ants": 0,
		"max_eggs": 0,
		"default_spawn": Vector2(-1635.0, 70.0),
		"beach_mobs": {
			"snail": {"count": 4, "surfaces": ["Floor_TidepoolShore", "Ledge_SnailDune"]},
			"clam": {"count": 3, "surfaces": ["Floor_TidepoolShore", "Ledge_SnailDune"]},
			"oyster": {"count": 2, "surfaces": ["Floor_TidepoolShore", "Ledge_HighReef"]},
			"hermit_crab": {"count": 3, "surfaces": ["Floor_CrabCove", "Ledge_CrabReef", "Ledge_HighReef"]},
			"crab": {"count": 3, "surfaces": ["Floor_CrabCove", "Ledge_CrabReef"]},
		},
	},
	"PayonAntTunnel": {
		"region_name": "Deephollow Dungeon",
		"map_display_name": "Payon Ant Tunnel I",
		"biome": "cavern",
		"origin_x": 5000.0,
		"left_wall_x": 3740.0,
		"right_wall_x": 6260.0,
		"ceiling_y": -560.0,
		"max_ants": 8,
		"max_total_ants": 16,
		"max_eggs": 7,
		"default_spawn": Vector2(3960.0, 70.0),
	},
}

var ZONE_CONFIG: Dictionary = {}

@export_group("Map Info")
@export var region_name: String = "Tutorial Island"
@export var map_display_name: String = "Sunshore Island"

@export_group("Spawning")
@export var player_scene: PackedScene = preload("res://scenes/player.tscn")
@export var ant_scene: PackedScene = preload("res://scenes/ant.tscn")
@export var ant_egg_scene: PackedScene = preload("res://scenes/ant_egg.tscn")
@export var loot_drop_scene: PackedScene = preload("res://scenes/loot_drop.tscn")
@export var edge_margin: float = 36.0
@export var ant_half_height: float = 15.0
@export var egg_half_height: float = 22.0
@export var beach_mob_half_height: float = 14.0

const BEACH_MOB_SCENES: Dictionary = {
	"snail": preload("res://scenes/mobs/snail.tscn"),
	"clam": preload("res://scenes/mobs/clam.tscn"),
	"oyster": preload("res://scenes/mobs/oyster.tscn"),
	"hermit_crab": preload("res://scenes/mobs/hermit_crab.tscn"),
	"crab": preload("res://scenes/mobs/crab.tscn"),
	"slime": preload("res://scenes/mobs/slime.tscn"),
	"shroom": preload("res://scenes/mobs/shroom.tscn"),
	"stump": preload("res://scenes/mobs/stump.tscn"),
	"boar": preload("res://scenes/mobs/boar.tscn"),
	"octo": preload("res://scenes/mobs/octo.tscn"),
}

@onready var players_container: Node2D = $Players
@onready var enemies_container: Node2D = $Enemies
@onready var loot_container: Node2D = get_node_or_null("LootDrops")
@onready var zones_container: Node2D = get_node_or_null("Zones")

var vendor_economies: Dictionary = {}  # vendor_id -> ShopEconomy (auto-assigned to EVERY vendor!)
var shop_economy: ShopEconomy = null   # Default convenience alias -> Merchant Tilly
var _beach_pbg: ParallaxBackground = null
var _payon_pbg: ParallaxBackground = null
var _beach_zenith: ColorRect = null
var _beach_abyss: ColorRect = null
var _beach_far_spr: Sprite2D = null
var _beach_mid_spr: Sprite2D = null
var _cavern_bg_rect: ColorRect = null
var _cavern_far_spr: Sprite2D = null
var _cavern_mid_layer: ParallaxLayer = null

var _ant_counter: int = 0
var _egg_counter: int = 0
var _beach_mob_counter: int = 0
var _loot_counter: int = 0
var _zone_active_ants: Dictionary = {"SunshoreBeach": 0, "PayonAntTunnel": 0}
var _zone_active_eggs: Dictionary = {"SunshoreBeach": 0, "PayonAntTunnel": 0}
var _zone_active_beach_mobs: Dictionary = {}


func _ready() -> void:
	ZONE_CONFIG = BASE_ZONE_CONFIG.duplicate(true)
	var vic_cfgs: Dictionary = VictoriaIslandBuilder.get_zone_configs()
	for zk in vic_cfgs.keys():
		ZONE_CONFIG[zk] = vic_cfgs[zk]
	VictoriaIslandBuilder.build_all_zones(self, zones_container)

	_register_all_vendors()
	_build_beach_atmosphere()
	_build_cavern_atmosphere()
	set_active_visual_zone("SunshoreBeach")

	if not multiplayer.is_server():
		return

	NetworkManager.player_connected.connect(_spawn_player)
	NetworkManager.player_disconnected.connect(_despawn_player)

	for peer_id in multiplayer.get_peers():
		_spawn_player(peer_id)

	# Wait 1 frame so all editor-placed platform nodes finish registering into "spawn_surfaces"
	await get_tree().process_frame
	_register_all_vendors()
	for zname in ZONE_CONFIG.keys():
		var cfg: Dictionary = ZONE_CONFIG[zname]
		for _i in range(int(cfg["max_ants"])):
			_spawn_ant_random(zname)
		for _j in range(int(cfg["max_eggs"])):
			_spawn_egg_random(zname)
		var bmobs: Dictionary = cfg.get("beach_mobs", {})
		for mob_kind in bmobs.keys():
			var target_n: int = int(bmobs[mob_kind].get("count", 0))
			for _k in range(target_n):
				_spawn_beach_mob(zname, str(mob_kind))


func _process(delta: float) -> void:
	# Tick every vendor's 30-45 minute dynamic pricing reset timer!
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		var any_reset: bool = false
		for vid in vendor_economies.keys():
			var econ: ShopEconomy = vendor_economies[vid]
			if econ.advance_reset_timer(delta):
				any_reset = true
				print("[SERVER] Dynamic pricing reset for vendor: ", econ.vendor_name, " (next in ", econ.get_reset_countdown_text(), ")")
		if any_reset:
			_broadcast_all_markets(true)
	else:
		# Smooth client-side countdown display between server snapshots
		for vid in vendor_economies.keys():
			var econ: ShopEconomy = vendor_economies[vid]
			econ.seconds_until_reset = maxf(0.0, econ.seconds_until_reset - delta)


func _register_all_vendors() -> void:
	# Automatically assign a full dynamic-pricing ShopEconomy (with ±50% swing,
	# exact-qty trade, and 30-45m reset) to EVERY vendor NPC placed in any zone!
	get_vendor_economy("tilly", "Merchant Tilly")
	for n in get_tree().get_nodes_in_group("tutorial_npcs"):
		var nid: String = str(n.get("npc_id"))
		var is_v: bool = bool(n.get("is_vendor")) or nid == "tilly"
		if is_v and nid != "":
			var nname: String = str(n.get("npc_name"))
			get_vendor_economy(nid, nname if nname != "" else nid.capitalize())
	shop_economy = get_vendor_economy("tilly", "Merchant Tilly")


func get_vendor_economy(vendor_id: String, fallback_name: String = "") -> ShopEconomy:
	var vid: String = vendor_id if vendor_id != "" else "tilly"
	if not vendor_economies.has(vid):
		var vname: String = fallback_name if fallback_name != "" else ("Merchant Tilly" if vid == "tilly" else vid.capitalize())
		vendor_economies[vid] = ShopEconomy.new(vid, vname)
	return vendor_economies[vid]


# --- ZONE LOOKUPS & VISUAL SWITCHING ---

func get_zone_node(zone_name: String) -> Node2D:
	if zones_container:
		var z := zones_container.get_node_or_null(zone_name) as Node2D
		if z:
			return z
	return self


func get_zone_region_name(zone_name: String) -> String:
	var cfg: Dictionary = ZONE_CONFIG.get(zone_name, {})
	return str(cfg.get("region_name", region_name))


func get_zone_display_name(zone_name: String) -> String:
	var cfg: Dictionary = ZONE_CONFIG.get(zone_name, {})
	return str(cfg.get("map_display_name", map_display_name))


func get_zone_spawn_position(zone_name: String) -> Vector2:
	var znode := get_zone_node(zone_name)
	if znode:
		var marker := znode.get_node_or_null("ZoneSpawnPoint") as Marker2D
		if marker:
			return marker.global_position
	var cfg: Dictionary = ZONE_CONFIG.get(zone_name, {})
	return cfg.get("default_spawn", Vector2(-1030.0, 70.0))


func get_zone_bounds(zone_name: String) -> Rect2:
	var cfg: Dictionary = ZONE_CONFIG.get(zone_name, ZONE_CONFIG["SunshoreBeach"])
	var min_x: float = float(cfg["left_wall_x"]) + 40.0
	var max_x: float = float(cfg["right_wall_x"]) - 40.0
	var min_y: float = float(cfg["ceiling_y"]) + 20.0
	var max_y: float = 260.0
	var znode := get_zone_node(zone_name)
	if znode:
		var plats_node := znode.get_node_or_null("MapLayout/Platforms")
		if plats_node:
			for child in plats_node.get_children():
				if child is Node2D:
					min_y = minf(min_y, child.global_position.y - 120.0)
					max_y = maxf(max_y, child.global_position.y + 70.0)
	return Rect2(Vector2(min_x, min_y), Vector2(maxf(200.0, max_x - min_x), maxf(200.0, max_y - min_y)))


func get_map_bounds() -> Rect2:
	return get_zone_bounds("SunshoreBeach")


func get_spawn_position() -> Vector2:
	return get_zone_spawn_position("SunshoreBeach")


func is_outdoor_zone(zone_name: String) -> bool:
	var cfg: Dictionary = ZONE_CONFIG.get(zone_name, {})
	var biome: String = str(cfg.get("biome", "coastal"))
	var pal: Dictionary = VictoriaIslandBuilder.BIOME_PALETTES.get(biome, {})
	return bool(pal.get("use_outdoor_sky", zone_name == "SunshoreBeach"))


func set_active_visual_zone(zone_name: String) -> void:
	var cfg: Dictionary = ZONE_CONFIG.get(zone_name, {})
	var biome: String = str(cfg.get("biome", "coastal" if zone_name == "SunshoreBeach" else "cavern"))
	var pal: Dictionary = VictoriaIslandBuilder.BIOME_PALETTES.get(biome, VictoriaIslandBuilder.BIOME_PALETTES["coastal"])
	var use_outdoor: bool = bool(pal.get("use_outdoor_sky", true))

	if _beach_pbg:
		_beach_pbg.visible = use_outdoor
		if use_outdoor:
			if _beach_zenith:
				_beach_zenith.color = pal["zenith"]
			if _beach_abyss:
				_beach_abyss.color = pal["abyss"]
			if _beach_far_spr:
				_beach_far_spr.modulate = pal["sky_mod"]
			if _beach_mid_spr:
				_beach_mid_spr.modulate = pal["mid_mod"]
	if _payon_pbg:
		_payon_pbg.visible = not use_outdoor
		if not use_outdoor:
			if _cavern_bg_rect:
				_cavern_bg_rect.color = pal["zenith"]
			if _cavern_far_spr:
				_cavern_far_spr.modulate = pal["sky_mod"]
			if _cavern_mid_layer:
				_cavern_mid_layer.modulate = pal["mid_mod"]


# --- ZONE 1: SUNSHORE BEACH ATMOSPHERE ---

func _build_beach_atmosphere() -> void:
	var cfg: Dictionary = ZONE_CONFIG["SunshoreBeach"]
	var left_x: float = float(cfg["left_wall_x"])
	var right_x: float = float(cfg["right_wall_x"])
	var ceil_y: float = float(cfg["ceiling_y"])

	var amb := Node2D.new()
	amb.name = "BeachAtmosphere"
	add_child(amb)
	move_child(amb, 0)

	# 1. Seamless 3-Layer Tropical Sky, Distant Islands & Rolling Surf Parallax Backdrop!
	_beach_pbg = ParallaxBackground.new()
	_beach_pbg.layer = -10
	amb.add_child(_beach_pbg)

	# Layer 0 (Fixed Backdrop): Exact zenith sky fill above + deep sea fill below + ONE radiant sun!
	var sky_fill := ParallaxLayer.new()
	sky_fill.motion_scale = Vector2.ZERO
	_beach_pbg.add_child(sky_fill)

	_beach_zenith = ColorRect.new()
	_beach_zenith.position = Vector2(-2800.0, -1800.0)
	_beach_zenith.size = Vector2(5600.0, 1800.0)
	_beach_zenith.color = Color(0.306, 0.698, 0.973, 1.0)  # Matches top pixel row of bg_beach_sky.png!
	sky_fill.add_child(_beach_zenith)

	_beach_abyss = ColorRect.new()
	_beach_abyss.position = Vector2(-2800.0, 0.0)
	_beach_abyss.size = Vector2(5600.0, 1800.0)
	_beach_abyss.color = Color(0.188, 0.737, 0.831, 1.0)  # Matches bottom pixel row of bg_beach_sky.png!
	sky_fill.add_child(_beach_abyss)

	# Layer 1 (Far Sky, Clouds, Distant Islands + Lighthouse & Sparkling Sea — seamlessly mirrored every 1280px!)
	var far_layer := ParallaxLayer.new()
	far_layer.motion_scale = Vector2(0.12, 0.05)
	far_layer.motion_mirroring = Vector2(1280.0, 0.0)
	_beach_pbg.add_child(far_layer)

	_beach_far_spr = Sprite2D.new()
	_beach_far_spr.texture = TEX_BG_BEACH
	_beach_far_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_beach_far_spr.centered = false
	_beach_far_spr.scale = Vector2(2.0, 2.0)  # 640x360 -> 1280x720: horizon at y=-66, full sea coverage to y=+230!
	_beach_far_spr.position = Vector2(0.0, -490.0)
	far_layer.add_child(_beach_far_spr)

	# Single Radiant Tropical Sun (placed above far sky gradient, never duplicated!)
	var sun_layer := ParallaxLayer.new()
	sun_layer.motion_scale = Vector2(0.03, 0.02)
	_beach_pbg.add_child(sun_layer)
	for sun_ring in [
		[108.0, Color(1.0, 0.96, 0.72, 0.14)],
		[72.0,  Color(1.0, 0.96, 0.76, 0.24)],
		[44.0,  Color(1.0, 0.95, 0.68, 0.55)],
		[28.0,  Color(1.0, 0.99, 0.88, 0.96)],
	]:
		var spoly := Polygon2D.new()
		var spts := PackedVector2Array()
		var srad: float = sun_ring[0]
		for k in range(24):
			var ang: float = TAU * float(k) / 24.0
			spts.append(Vector2(cos(ang) * srad, sin(ang) * srad))
		spoly.polygon = spts
		spoly.color = sun_ring[1]
		spoly.position = Vector2(360.0, -255.0)
		sun_layer.add_child(spoly)

	# Layer 2 (Midground Sailboat & Foamy Rolling Shoreline Surf — seamlessly mirrored every 1280px!)
	var mid_layer := ParallaxLayer.new()
	mid_layer.motion_scale = Vector2(0.32, 0.12)
	mid_layer.motion_mirroring = Vector2(1280.0, 0.0)
	_beach_pbg.add_child(mid_layer)

	_beach_mid_spr = Sprite2D.new()
	_beach_mid_spr.texture = TEX_BG_BEACH_MID
	_beach_mid_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_beach_mid_spr.centered = false
	_beach_mid_spr.scale = Vector2(2.0, 2.0)  # 640x120 -> 1280x240: surf laps gently right behind the sandy shore!
	_beach_mid_spr.position = Vector2(0.0, -34.0)
	mid_layer.add_child(_beach_mid_spr)

	# 2. Warm Diagonal Sunbeams across Sunshore Beach
	var beams := Node2D.new()
	beams.z_index = -3
	amb.add_child(beams)
	for b in [
		[-1320.0, 130.0, 230.0, 0.08],
		[ -520.0, 150.0, 270.0, 0.09],
		[  340.0, 150.0, 260.0, 0.09],
		[ 1240.0, 140.0, 240.0, 0.08],
	]:
		var poly := Polygon2D.new()
		poly.polygon = PackedVector2Array([
			Vector2(b[0] - b[1] * 0.5, ceil_y),
			Vector2(b[0] + b[1] * 0.5, ceil_y),
			Vector2(b[0] + b[2] * 0.5 + 95.0, 260.0),
			Vector2(b[0] - b[2] * 0.5 + 35.0, 260.0),
		])
		poly.color = Color(1.0, 0.98, 0.80, b[3])
		beams.add_child(poly)

	# 3. Invisible Shoreline Boundary Walls (left ocean edge & right cliff edge)
	_add_invisible_boundary_wall(amb, left_x, -120.0, 80.0, 1100.0)
	_add_invisible_boundary_wall(amb, right_x, -120.0, 80.0, 1100.0)

	# 4. Gentle Golden Sea-Breeze Sparkles
	var sparkles := CPUParticles2D.new()
	sparkles.name = "BeachBreezeSparkles"
	sparkles.position = Vector2(0.0, -90.0)
	sparkles.amount = 56
	sparkles.lifetime = 6.5
	sparkles.preprocess = 3.0
	sparkles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sparkles.emission_rect_extents = Vector2(1680.0, 280.0)
	sparkles.direction = Vector2(0.85, -0.15)
	sparkles.spread = 28.0
	sparkles.gravity = Vector2(0.0, -1.5)
	sparkles.initial_velocity_min = 10.0
	sparkles.initial_velocity_max = 26.0
	sparkles.scale_amount_min = 2.0
	sparkles.scale_amount_max = 3.5
	sparkles.color = Color(1.0, 0.98, 0.82, 0.42)
	sparkles.z_index = 12
	amb.add_child(sparkles)


# --- ZONE 2: PAYON ANT TUNNEL ATMOSPHERE ---

func _build_cavern_atmosphere() -> void:
	var cfg: Dictionary = ZONE_CONFIG["PayonAntTunnel"]
	var ox: float = float(cfg["origin_x"])
	var left_x: float = float(cfg["left_wall_x"])
	var right_x: float = float(cfg["right_wall_x"])
	var ceil_y: float = float(cfg["ceiling_y"])

	var amb := Node2D.new()
	amb.name = "CavernAtmosphere"
	add_child(amb)
	move_child(amb, 1)

	# 1. Misty Payon Cave Parallax Subterranean Backdrop + Weathered Wooden Mine Pillars
	_payon_pbg = ParallaxBackground.new()
	_payon_pbg.layer = -10
	amb.add_child(_payon_pbg)

	var bg_fill_layer := ParallaxLayer.new()
	bg_fill_layer.motion_scale = Vector2.ZERO
	_payon_pbg.add_child(bg_fill_layer)
	_cavern_bg_rect = ColorRect.new()
	_cavern_bg_rect.position = Vector2(-2400.0, -1400.0)
	_cavern_bg_rect.size = Vector2(4800.0, 2800.0)
	_cavern_bg_rect.color = Color(0.06, 0.085, 0.125, 1.0)
	bg_fill_layer.add_child(_cavern_bg_rect)

	var far_layer := ParallaxLayer.new()
	far_layer.motion_scale = Vector2(0.24, 0.16)
	far_layer.motion_mirroring = Vector2(1024.0, 0.0)
	_payon_pbg.add_child(far_layer)

	_cavern_far_spr = Sprite2D.new()
	_cavern_far_spr.texture = TEX_BG_PAYON
	_cavern_far_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cavern_far_spr.centered = false
	_cavern_far_spr.scale = Vector2(2.0, 2.3)
	_cavern_far_spr.position = Vector2(-512.0, -560.0)
	far_layer.add_child(_cavern_far_spr)

	_cavern_mid_layer = ParallaxLayer.new()
	_cavern_mid_layer.motion_scale = Vector2(0.52, 0.32)
	_cavern_mid_layer.motion_mirroring = Vector2(1280.0, 0.0)
	_payon_pbg.add_child(_cavern_mid_layer)

	for px in [-520.0, -140.0, 260.0, 580.0]:
		var pil := Sprite2D.new()
		pil.texture = TEX_TIMBER_PILLAR
		pil.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pil.scale = Vector2(2.0, 4.4)
		pil.position = Vector2(px, -110.0)
		pil.modulate = Color(0.62, 0.68, 0.78, 0.85)
		_cavern_mid_layer.add_child(pil)

	# 2. Cool Moonlight / Mist Shafts filtering through Payon Cave ceiling fissures
	var beams := Node2D.new()
	beams.z_index = -3
	amb.add_child(beams)
	for b in [
		[ox - 940.0, 100.0, 190.0, 0.07],
		[ox - 120.0, 160.0, 290.0, 0.09],
		[ox + 880.0, 130.0, 240.0, 0.08],
	]:
		var poly := Polygon2D.new()
		poly.polygon = PackedVector2Array([
			Vector2(b[0] - b[1] * 0.5, ceil_y),
			Vector2(b[0] + b[1] * 0.5, ceil_y),
			Vector2(b[0] + b[2] * 0.5 + 85.0, 260.0),
			Vector2(b[0] - b[2] * 0.5 + 35.0, 260.0),
		])
		poly.color = Color(0.64, 0.86, 1.0, b[3])
		beams.add_child(poly)

	# 3. Solid Left & Right Cave Boundary Walls + Stalactite Ceiling Cap
	_add_stone_boundary_wall(amb, left_x, -160.0, 80.0, 1100.0)
	_add_stone_boundary_wall(amb, right_x, -160.0, 80.0, 1100.0)

	var ceil_rect := ColorRect.new()
	ceil_rect.position = Vector2(left_x - 200.0, ceil_y - 360.0)
	ceil_rect.size = Vector2((right_x - left_x) + 400.0, 360.0)
	ceil_rect.color = Color(0.05, 0.07, 0.105, 1.0)
	ceil_rect.z_index = 4
	amb.add_child(ceil_rect)

	var x: float = left_x + 40.0
	var idx: int = 0
	while x < right_x - 40.0:
		var lx: float = x - ox
		if absf(lx + 940.0) > 65.0 and absf(lx + 120.0) > 85.0 and absf(lx - 880.0) > 70.0:
			var stal := Sprite2D.new()
			stal.texture = TEX_STALACTITE
			stal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			var sc: float = 1.65 if (idx % 2 == 0) else 2.0
			stal.scale = Vector2(sc if idx % 3 != 0 else -sc, sc)
			stal.position = Vector2(x, ceil_y + (24.0 * sc) - 6.0)
			stal.z_index = 3
			amb.add_child(stal)
		x += 108.0
		idx += 1

	# 4. Drifting Payon Cave Mist & Firefly Motes
	var motes := CPUParticles2D.new()
	motes.name = "PayonCaveMotes"
	motes.position = Vector2(ox, -140.0)
	motes.amount = 64
	motes.lifetime = 8.0
	motes.preprocess = 4.0
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(1150.0, 340.0)
	motes.direction = Vector2(0.25, -0.6)
	motes.spread = 55.0
	motes.gravity = Vector2(0.0, -2.5)
	motes.initial_velocity_min = 4.0
	motes.initial_velocity_max = 14.0
	motes.scale_amount_min = 2.0
	motes.scale_amount_max = 4.0
	motes.color = Color(0.68, 0.94, 0.88, 0.34)
	motes.z_index = 12
	amb.add_child(motes)


func _add_invisible_boundary_wall(parent: Node2D, cx: float, cy: float, w: float, h: float) -> void:
	var wall := StaticBody2D.new()
	wall.position = Vector2(cx, cy)
	parent.add_child(wall)
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(w, h)
	col.shape = rect
	wall.add_child(col)


func _add_stone_boundary_wall(parent: Node2D, cx: float, cy: float, w: float, h: float) -> void:
	var wall := StaticBody2D.new()
	wall.position = Vector2(cx, cy)
	parent.add_child(wall)

	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(w, h)
	col.shape = rect
	wall.add_child(col)

	var spr := Sprite2D.new()
	spr.texture = TEX_WALL
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	spr.region_enabled = true
	spr.region_rect = Rect2(0.0, 0.0, w / 1.5, h / 1.5)
	spr.scale = Vector2(1.5, 1.5)
	spr.z_index = 4
	wall.add_child(spr)


# --- MULTIPLAYER PLAYER & PER-ZONE ENEMY SPAWNING ---

func _spawn_player(peer_id: int) -> void:
	if players_container.has_node(str(peer_id)):
		return

	var player := player_scene.instantiate()
	player.name = str(peer_id)
	var base_pos: Vector2 = get_zone_spawn_position("SunshoreBeach")
	var spawn_pos: Vector2 = base_pos + Vector2(randf_range(-20.0, 20.0), 0.0)
	# Set position BEFORE add_child so MultiplayerSpawner replicates the far-left spawn immediately!
	player.position = spawn_pos
	players_container.add_child(player)
	player.global_position = spawn_pos
	if peer_id != 1:
		player.call_deferred("_send_initial_spawn_to_owner", "SunshoreBeach", spawn_pos)
		_sync_all_vendor_markets.rpc_id(peer_id, _export_all_vendor_snapshots(), false)
	print("[SERVER] Spawned player for peer ", peer_id, " on Sunshore Island at ", spawn_pos)


func _despawn_player(peer_id: int) -> void:
	if players_container.has_node(str(peer_id)):
		players_container.get_node(str(peer_id)).queue_free()
		print("[SERVER] Despawned player for peer ", peer_id)


func _get_zone_spawn_surfaces(zone_name: String) -> Array[Node2D]:
	var out: Array[Node2D] = []
	var znode := get_zone_node(zone_name)
	if not znode:
		return out
	var plats := znode.get_node_or_null("MapLayout/Platforms")
	if not plats:
		return out
	for child in plats.get_children():
		if child is Node2D and child.is_in_group("spawn_surfaces"):
			out.append(child)
	return out


func _get_random_surface_point(zone_name: String, half_height: float) -> Vector2:
	var surfaces := _get_zone_spawn_surfaces(zone_name)
	if surfaces.is_empty():
		return get_zone_spawn_position(zone_name)

	var surface: Node2D = surfaces.pick_random()
	var col := surface.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if not col or col.disabled or not (col.shape is RectangleShape2D):
		return surface.global_position - Vector2(0.0, half_height)

	var size: Vector2 = col.shape.size * col.global_scale
	var half_w: float = maxf(0.0, (size.x * 0.5) - edge_margin)
	var random_x: float = col.global_position.x + randf_range(-half_w, half_w)
	var surface_top_y: float = col.global_position.y - (size.y * 0.5) - half_height

	return Vector2(random_x, surface_top_y)


func _spawn_ant_random(zone_name: String) -> void:
	_spawn_ant_at(zone_name, _get_random_surface_point(zone_name, ant_half_height))


func _spawn_ant_at(zone_name: String, spawn_pos: Vector2, force_spawn: bool = false) -> void:
	var cfg: Dictionary = ZONE_CONFIG.get(zone_name, {})
	if cfg.is_empty():
		return
	var cur_ants: int = int(_zone_active_ants.get(zone_name, 0))
	if not force_spawn and cur_ants >= int(cfg["max_total_ants"]):
		return
	_ant_counter += 1
	_zone_active_ants[zone_name] = cur_ants + 1
	var ant := ant_scene.instantiate()
	ant.name = "Ant_%d" % _ant_counter
	enemies_container.add_child(ant)
	ant.global_position = spawn_pos
	ant.tree_exited.connect(_on_ant_died.bind(zone_name))


func _on_ant_died(zone_name: String) -> void:
	_zone_active_ants[zone_name] = maxi(0, int(_zone_active_ants.get(zone_name, 0)) - 1)
	if not is_inside_tree() or not multiplayer.is_server():
		return
	await get_tree().create_timer(4.0).timeout
	var cfg: Dictionary = ZONE_CONFIG.get(zone_name, {})
	if not is_inside_tree():
		return
	if int(_zone_active_ants.get(zone_name, 0)) < int(cfg.get("max_ants", 0)):
		_spawn_ant_random(zone_name)
	# If eggs were paused at max_total_ants, top eggs back up once players clear ants!
	if int(_zone_active_eggs.get(zone_name, 0)) < int(cfg.get("max_eggs", 0)):
		_spawn_egg_random(zone_name)


func _spawn_egg_random(zone_name: String) -> void:
	var cfg: Dictionary = ZONE_CONFIG.get(zone_name, {})
	if cfg.is_empty():
		return
	var cur_eggs: int = int(_zone_active_eggs.get(zone_name, 0))
	var cur_ants: int = int(_zone_active_ants.get(zone_name, 0))
	# Don't queue extra eggs if the zone is already at full ant population;
	# once an egg exists, it is 100% guaranteed to hatch into a live Ant!
	if cur_eggs >= int(cfg["max_eggs"]) or cur_ants >= int(cfg["max_total_ants"]):
		return
	_egg_counter += 1
	_zone_active_eggs[zone_name] = cur_eggs + 1
	var egg := ant_egg_scene.instantiate()
	egg.name = "AntEgg_%d" % _egg_counter
	enemies_container.add_child(egg)
	egg.global_position = _get_random_surface_point(zone_name, egg_half_height)
	egg.hatched.connect(_on_egg_hatched.bind(zone_name))
	egg.tree_exited.connect(_on_egg_removed.bind(zone_name))


func _on_egg_hatched(egg_pos: Vector2, zone_name: String) -> void:
	if not is_inside_tree() or not multiplayer.is_server():
		return
	# Defer safely out of physics step & ALWAYS force-spawn the Ant so no hatching egg ever vanishes!
	var hatch_pos: Vector2 = egg_pos + Vector2(0.0, egg_half_height - ant_half_height - 2.0)
	call_deferred("_spawn_ant_at", zone_name, hatch_pos, true)


func _on_egg_removed(zone_name: String) -> void:
	_zone_active_eggs[zone_name] = maxi(0, int(_zone_active_eggs.get(zone_name, 0)) - 1)
	if not is_inside_tree() or not multiplayer.is_server():
		return
	await get_tree().create_timer(10.0).timeout
	var cfg: Dictionary = ZONE_CONFIG.get(zone_name, {})
	if is_inside_tree() and int(_zone_active_eggs.get(zone_name, 0)) < int(cfg.get("max_eggs", 0)):
		_spawn_egg_random(zone_name)


func _get_named_surface_point(zone_name: String, surface_names: Array, half_height: float) -> Vector2:
	var znode := get_zone_node(zone_name)
	var candidates: Array[Node2D] = []
	if znode:
		var plats := znode.get_node_or_null("MapLayout/Platforms")
		if plats:
			for sname in surface_names:
				var node := plats.get_node_or_null(str(sname)) as Node2D
				if node:
					candidates.append(node)
	if candidates.is_empty():
		return _get_random_surface_point(zone_name, half_height)
	var surface: Node2D = candidates.pick_random()
	var col := surface.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if not col or col.disabled or not (col.shape is RectangleShape2D):
		return surface.global_position - Vector2(0.0, half_height)
	var size: Vector2 = col.shape.size * col.global_scale
	var half_w: float = maxf(0.0, (size.x * 0.5) - edge_margin)
	var random_x: float = col.global_position.x + randf_range(-half_w, half_w)
	var surface_top_y: float = col.global_position.y - (size.y * 0.5) - half_height
	return Vector2(random_x, surface_top_y)


func _spawn_beach_mob(zone_name: String, mob_kind: String) -> void:
	var cfg: Dictionary = ZONE_CONFIG.get(zone_name, {})
	var bmobs: Dictionary = cfg.get("beach_mobs", {})
	if not bmobs.has(mob_kind) or not BEACH_MOB_SCENES.has(mob_kind):
		return
	var spec: Dictionary = bmobs[mob_kind]
	var max_n: int = int(spec.get("count", 0))
	var key: String = "%s:%s" % [zone_name, mob_kind]
	var cur_n: int = int(_zone_active_beach_mobs.get(key, 0))
	if cur_n >= max_n:
		return
	_beach_mob_counter += 1
	_zone_active_beach_mobs[key] = cur_n + 1
	var mob_scene: PackedScene = BEACH_MOB_SCENES[mob_kind]
	var mob := mob_scene.instantiate()
	mob.name = "%s_%d" % [mob_kind.capitalize(), _beach_mob_counter]
	enemies_container.add_child(mob)
	var surfaces: Array = spec.get("surfaces", [])
	mob.global_position = _get_named_surface_point(zone_name, surfaces, beach_mob_half_height)
	mob.tree_exited.connect(_on_beach_mob_died.bind(zone_name, mob_kind))


func _on_beach_mob_died(zone_name: String, mob_kind: String) -> void:
	var key: String = "%s:%s" % [zone_name, mob_kind]
	_zone_active_beach_mobs[key] = maxi(0, int(_zone_active_beach_mobs.get(key, 0)) - 1)
	if not is_inside_tree() or not multiplayer.is_server():
		return
	await get_tree().create_timer(4.5).timeout
	if is_inside_tree():
		_spawn_beach_mob(zone_name, mob_kind)


# --- LOOT DROPS & DYNAMIC SUPPLY/DEMAND SHOP ECONOMY ---

func spawn_loot_drop(world_pos: Vector2, res_path: String, qty: int = 1) -> void:
	if not multiplayer.is_server():
		return
	if not loot_container or not loot_drop_scene:
		return
	if res_path == "" or not ResourceLoader.exists(res_path):
		return
	_loot_counter += 1
	var drop := loot_drop_scene.instantiate()
	drop.name = "Loot_%d" % _loot_counter
	drop.item_resource_path = res_path
	drop.quantity = maxi(1, qty)
	drop.global_position = world_pos + Vector2(randf_range(-12.0, 12.0), -10.0)
	loot_container.add_child(drop)


func _export_all_vendor_snapshots() -> Dictionary:
	var all_snaps: Dictionary = {}
	for vid in vendor_economies.keys():
		all_snaps[vid] = (vendor_economies[vid] as ShopEconomy).export_snapshot()
	return all_snaps


func _broadcast_all_markets(was_reset: bool = false) -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_sync_all_vendor_markets.rpc(_export_all_vendor_snapshots(), was_reset)
	else:
		market_updated.emit()


@rpc("any_peer", "call_local", "reliable")
func _sync_all_vendor_markets(all_snaps: Dictionary, was_reset: bool = false) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	for vid in all_snaps.keys():
		var econ: ShopEconomy = get_vendor_economy(str(vid))
		econ.apply_snapshot(all_snaps[vid])
	shop_economy = get_vendor_economy("tilly", "Merchant Tilly")
	market_updated.emit()
	if was_reset:
		for p in get_tree().get_nodes_in_group("players"):
			if p.is_multiplayer_authority() and p.has_method("_spawn_floating_notice"):
				p._spawn_floating_notice("Vendor Prices Reset!", Color(1.0, 0.92, 0.42))


func server_process_shop_buy(player: Node, vendor_id: String, item_id: String, qty: int) -> void:
	if not multiplayer.is_server() or not ShopEconomy.CATALOG.has(item_id) or qty <= 0:
		return
	var entry: Dictionary = ShopEconomy.CATALOG[item_id]
	if not bool(entry["shop_buyable"]):
		return
	var max_q: int = int(entry.get("max_buy_qty", 999))
	var buy_qty: int = clampi(qty, 1, max_q)
	var econ: ShopEconomy = get_vendor_economy(vendor_id)
	var cost: int = econ.quote_buy_total(item_id, buy_qty)
	if int(player.get("blits")) < cost:
		_notify_player_trade_msg(player, "Not enough Blits! Need %s" % player.format_blits(cost), Color(1.0, 0.50, 0.38))
		return
	var res_path: String = str(entry["res_path"])
	if not player.server_give_item(res_path, buy_qty):
		_notify_player_trade_msg(player, "Inventory is full!", Color(1.0, 0.55, 0.35))
		return
	var paid: int = econ.commit_buy(item_id, buy_qty)
	player.blits -= paid
	player._sync_vitals_and_economy()
	_broadcast_all_markets(false)
	_notify_player_trade_msg(player, "Bought %dx %s (-%s)" % [buy_qty, str(entry["name"]), player.format_blits(paid)], Color(0.76, 0.96, 1.0))


func server_process_shop_sell(player: Node, vendor_id: String, slot_idx: int, qty: int) -> void:
	if not multiplayer.is_server() or qty <= 0:
		return
	if slot_idx < 0 or slot_idx >= player.inventory.size():
		return
	var slot = player.inventory[slot_idx]
	if not (slot is Dictionary) or not (slot.get("item") is Resource):
		return
	var res: Resource = slot["item"]
	var avail: int = int(slot.get("count", 0))
	var sell_qty: int = mini(qty, avail)
	if sell_qty <= 0:
		return

	var econ: ShopEconomy = get_vendor_economy(vendor_id)
	var item_id: String = econ.get_item_id_for_resource(res)
	if item_id == "":
		_notify_player_trade_msg(player, "%s doesn't buy that item." % econ.vendor_name, Color(1.0, 0.72, 0.45))
		return

	if not player.server_remove_slot_item(slot_idx, sell_qty):
		return
	var earned: int = econ.commit_sell(item_id, sell_qty)
	player.blits += earned
	var item_label: String = str(ShopEconomy.CATALOG[item_id]["name"])
	# Record in this player's session-only Buy-Back stack (wiped the instant they close the shop!)
	player.shop_buyback_entries.push_front({
		"vendor_id": econ.vendor_id,
		"item_id": item_id,
		"res_path": res.resource_path,
		"name": item_label,
		"qty": sell_qty,
		"price_paid": earned,
	})
	player._sync_vitals_and_economy()
	player._sync_buyback_to_owner()
	_broadcast_all_markets(false)
	_notify_player_trade_msg(player, "Sold %dx %s (+%s)" % [sell_qty, item_label, player.format_blits(earned)], Color(1.0, 0.90, 0.36))


func server_process_shop_buyback(player: Node, vendor_id: String, buyback_idx: int) -> void:
	if not multiplayer.is_server():
		return
	if buyback_idx < 0 or buyback_idx >= player.shop_buyback_entries.size():
		return
	var entry: Dictionary = player.shop_buyback_entries[buyback_idx]
	if str(entry.get("vendor_id", "")) != vendor_id:
		return
	var refund_cost: int = int(entry.get("price_paid", 0))
	if int(player.get("blits")) < refund_cost:
		_notify_player_trade_msg(player, "Not enough Blits to buy back! Need %s" % player.format_blits(refund_cost), Color(1.0, 0.50, 0.38))
		return
	var rpath: String = str(entry.get("res_path", ""))
	var qty: int = int(entry.get("qty", 1))
	if not player.server_give_item(rpath, qty):
		_notify_player_trade_msg(player, "Inventory is full!", Color(1.0, 0.55, 0.35))
		return
	player.blits -= refund_cost
	player.shop_buyback_entries.remove_at(buyback_idx)
	# Reverse the vendor stock bump so accidental sell + buy-back leaves market clean!
	var econ: ShopEconomy = get_vendor_economy(vendor_id)
	var item_id: String = str(entry.get("item_id", ""))
	if item_id != "" and econ.stock.has(item_id):
		econ.stock[item_id] = maxf(0.0, float(econ.stock[item_id]) - float(qty))
	player._sync_vitals_and_economy()
	player._sync_buyback_to_owner()
	_broadcast_all_markets(false)
	_notify_player_trade_msg(player, "Bought back %dx %s (-%s)" % [qty, str(entry.get("name", "Item")), player.format_blits(refund_cost)], Color(0.64, 0.98, 0.78))


func _notify_player_trade_msg(player: Node, msg: String, color: Color) -> void:
	if not player:
		return
	var owner_id: int = player.get_multiplayer_authority()
	if multiplayer.has_multiplayer_peer() and owner_id != 1:
		_show_trade_notice.rpc_id(owner_id, player.global_position, msg, color)
	elif player.has_method("_spawn_floating_notice"):
		player._spawn_floating_notice(msg, color)


@rpc("any_peer", "call_local", "reliable")
func _show_trade_notice(world_pos: Vector2, msg: String, color: Color) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	if msg.begins_with("Bought") or msg.begins_with("Sold"):
		SoundManager.play("shop_coin", -1.0, 0.04)
	var lbl := Label.new()
	lbl.text = msg
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_color_override("font_color", color)
	lbl.z_index = 118
	get_tree().current_scene.add_child(lbl)
	lbl.global_position = world_pos + Vector2(-58.0, -68.0)
	var tw := lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "global_position:y", lbl.global_position.y - 34.0, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.35).set_delay(0.5)
	tw.chain().tween_callback(lbl.queue_free)
