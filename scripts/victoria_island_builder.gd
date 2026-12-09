class_name VictoriaIslandBuilder
extends RefCounted

## Procedurally assembles the complete Victoria Island–inspired mainland continent
## (6 Towns + 7 Main Field Maps — ZERO hidden streets!) under WorldMap/Zones.
## Every zone uses 100% original Steam-safe names, distinct biome palettes,
## varied-scale Trickster props, Shadow-Spirit town guides & dynamic-pricing vendors,
## and full bidirectional Golden-White MapleStory-style portals.

const PLAT_SCENE: PackedScene = preload("res://scenes/map_pieces/payon_platform.tscn")
const CLIMB_SCENE: PackedScene = preload("res://scenes/map_pieces/payon_climbable.tscn")
const PROP_SCENE: PackedScene = preload("res://scenes/map_pieces/payon_prop.tscn")
const NPC_SCENE: PackedScene = preload("res://scenes/map_pieces/tutorial_npc.tscn")
const PORTAL_SCENE: PackedScene = preload("res://scenes/map_pieces/map_portal.tscn")

const BIOME_PALETTES: Dictionary = {
	"coastal": {
		"ground": Color(1.0, 1.0, 1.0, 1.0),
		"ledge": Color(1.0, 1.0, 1.0, 1.0),
		"dock": Color(1.0, 1.0, 1.0, 1.0),
		"prop": Color(1.0, 1.0, 1.0, 1.0),
		"sky_mod": Color(0.96, 1.0, 1.04, 1.0),
		"mid_mod": Color(0.95, 1.0, 1.04, 1.0),
		"zenith": Color(0.28, 0.68, 0.98, 1.0),
		"abyss": Color(0.16, 0.68, 0.84, 1.0),
		"use_outdoor_sky": true,
	},
	"meadow": {
		"ground": Color(0.84, 1.08, 0.68, 1.0),
		"ledge": Color(0.80, 1.06, 0.64, 1.0),
		"dock": Color(1.04, 0.96, 0.84, 1.0),
		"prop": Color(0.96, 1.04, 0.90, 1.0),
		"sky_mod": Color(0.94, 1.04, 0.92, 1.0),
		"mid_mod": Color(0.74, 1.06, 0.72, 0.72),
		"zenith": Color(0.32, 0.74, 0.94, 1.0),
		"abyss": Color(0.30, 0.66, 0.42, 1.0),
		"use_outdoor_sky": true,
	},
	"forest": {
		"ground": Color(0.66, 0.98, 0.76, 1.0),
		"ledge": Color(0.62, 0.94, 0.74, 1.0),
		"dock": Color(0.82, 0.98, 0.86, 1.0),
		"prop": Color(0.84, 1.04, 0.88, 1.0),
		"sky_mod": Color(0.70, 0.96, 0.84, 1.0),
		"mid_mod": Color(0.46, 0.82, 0.66, 0.82),
		"zenith": Color(0.18, 0.48, 0.46, 1.0),
		"abyss": Color(0.10, 0.28, 0.24, 1.0),
		"use_outdoor_sky": true,
	},
	"canyon": {
		"ground": Color(1.22, 0.76, 0.56, 1.0),
		"ledge": Color(1.26, 0.84, 0.60, 1.0),
		"dock": Color(1.12, 0.84, 0.66, 1.0),
		"prop": Color(1.14, 0.88, 0.74, 1.0),
		"sky_mod": Color(1.18, 0.82, 0.64, 1.0),
		"mid_mod": Color(1.06, 0.72, 0.52, 0.65),
		"zenith": Color(0.76, 0.44, 0.34, 1.0),
		"abyss": Color(0.44, 0.24, 0.18, 1.0),
		"use_outdoor_sky": true,
	},
	"crossroads": {
		"ground": Color(0.94, 1.02, 0.82, 1.0),
		"ledge": Color(0.92, 0.98, 0.80, 1.0),
		"dock": Color(1.02, 0.96, 0.86, 1.0),
		"prop": Color(0.98, 1.0, 0.92, 1.0),
		"sky_mod": Color(1.02, 0.98, 0.90, 1.0),
		"mid_mod": Color(0.86, 0.94, 0.76, 0.68),
		"zenith": Color(0.36, 0.68, 0.88, 1.0),
		"abyss": Color(0.26, 0.48, 0.42, 1.0),
		"use_outdoor_sky": true,
	},
	"twilight": {
		"ground": Color(0.74, 0.80, 1.12, 1.0),
		"ledge": Color(0.70, 0.78, 1.14, 1.0),
		"dock": Color(0.80, 0.84, 1.08, 1.0),
		"prop": Color(0.86, 0.88, 1.10, 1.0),
		"sky_mod": Color(0.56, 0.60, 0.92, 1.0),
		"mid_mod": Color(0.42, 0.48, 0.76, 0.85),
		"zenith": Color(0.10, 0.12, 0.24, 1.0),
		"abyss": Color(0.06, 0.08, 0.16, 1.0),
		"use_outdoor_sky": false,
	},
	"cavern": {
		"ground": Color(0.78, 0.88, 1.14, 1.0),
		"ledge": Color(0.74, 0.92, 1.16, 1.0),
		"dock": Color(0.86, 0.90, 1.08, 1.0),
		"prop": Color(0.88, 0.94, 1.14, 1.0),
		"sky_mod": Color(0.82, 0.88, 1.12, 1.0),
		"mid_mod": Color(0.64, 0.78, 1.04, 0.90),
		"zenith": Color(0.06, 0.09, 0.16, 1.0),
		"abyss": Color(0.04, 0.06, 0.12, 1.0),
		"use_outdoor_sky": false,
	},
}


static func get_zone_configs() -> Dictionary:
	return {
		# --- 6 CLASSIC VICTORIA ISLAND TOWNS (Original Steam-Safe Names) ---
		"PortBreeze": {
			"region_name": "Victoria Island",
			"map_display_name": "Port Breeze Harbor",
			"biome": "coastal",
			"is_town": true,
			"origin_x": 10000.0,
			"left_wall_x": 8740.0,
			"right_wall_x": 11260.0,
			"ceiling_y": -520.0,
			"max_ants": 0, "max_total_ants": 0, "max_eggs": 0,
			"default_spawn": Vector2(9020.0, 70.0),
		},
		"Cloverton": {
			"region_name": "Victoria Island",
			"map_display_name": "Cloverton Village",
			"biome": "meadow",
			"is_town": true,
			"origin_x": 20000.0,
			"left_wall_x": 18540.0,
			"right_wall_x": 21460.0,
			"ceiling_y": -520.0,
			"max_ants": 0, "max_total_ants": 0, "max_eggs": 0,
			"default_spawn": Vector2(18980.0, 70.0),
		},
		"Elderwood": {
			"region_name": "Victoria Island",
			"map_display_name": "Elderwood Canopy",
			"biome": "forest",
			"is_town": true,
			"origin_x": 35000.0,
			"left_wall_x": 33740.0,
			"right_wall_x": 36260.0,
			"ceiling_y": -560.0,
			"max_ants": 0, "max_total_ants": 0, "max_eggs": 0,
			"default_spawn": Vector2(33980.0, 70.0),
		},
		"Cinderholm": {
			"region_name": "Victoria Island",
			"map_display_name": "Cinderholm Mesa",
			"biome": "canyon",
			"is_town": true,
			"origin_x": 45000.0,
			"left_wall_x": 43740.0,
			"right_wall_x": 46260.0,
			"ceiling_y": -540.0,
			"max_ants": 0, "max_total_ants": 0, "max_eggs": 0,
			"default_spawn": Vector2(45980.0, 70.0),
		},
		"Shadowport": {
			"region_name": "Victoria Island",
			"map_display_name": "Shadowport Skyline",
			"biome": "twilight",
			"is_town": true,
			"origin_x": 55000.0,
			"left_wall_x": 53740.0,
			"right_wall_x": 56260.0,
			"ceiling_y": -540.0,
			"max_ants": 0, "max_total_ants": 0, "max_eggs": 0,
			"default_spawn": Vector2(54020.0, 70.0),
		},
		"Deephollow": {
			"region_name": "Victoria Island",
			"map_display_name": "Deephollow Sanctuary",
			"biome": "cavern",
			"is_town": true,
			"origin_x": 70000.0,
			"left_wall_x": 68740.0,
			"right_wall_x": 71260.0,
			"ceiling_y": -560.0,
			"max_ants": 0, "max_total_ants": 0, "max_eggs": 0,
			"default_spawn": Vector2(69020.0, 70.0),
		},

		# --- 7 MAIN VICTORIA ISLAND FIELD MAPS (NO Hidden Streets!) ---
		"BreezeMeadow": {
			"region_name": "Victoria Island",
			"map_display_name": "Breeze Meadow",
			"biome": "meadow",
			"is_town": false,
			"origin_x": 15000.0,
			"left_wall_x": 13740.0,
			"right_wall_x": 16260.0,
			"ceiling_y": -520.0,
			"max_ants": 0, "max_total_ants": 0, "max_eggs": 0,
			"default_spawn": Vector2(13980.0, 70.0),
			"beach_mobs": {
				"snail": {"count": 3, "surfaces": ["Floor_Valley", "Ledge_WestHill"]},
				"slime": {"count": 4, "surfaces": ["Floor_Valley", "Ledge_SunCrest", "Ledge_EastKnoll"]},
			},
		},
		"CloverHuntingGround": {
			"region_name": "Victoria Island",
			"map_display_name": "Clover Hunting Ground",
			"biome": "meadow",
			"is_town": false,
			"origin_x": 25000.0,
			"left_wall_x": 23540.0,
			"right_wall_x": 26460.0,
			"ceiling_y": -540.0,
			"max_ants": 0, "max_total_ants": 0, "max_eggs": 0,
			"default_spawn": Vector2(23780.0, 70.0),
			"beach_mobs": {
				"slime": {"count": 4, "surfaces": ["Floor_Tier1", "Plat_Tier2_West", "Plat_Tier2_East"]},
				"shroom": {"count": 5, "surfaces": ["Plat_Tier2_West", "Plat_Tier2_East", "Plat_Tier3_Crown", "Plat_TopPerch"]},
			},
		},
		"SunkenWoods": {
			"region_name": "Victoria Island",
			"map_display_name": "Sunken Woods",
			"biome": "forest",
			"is_town": false,
			"origin_x": 30000.0,
			"left_wall_x": 28740.0,
			"right_wall_x": 31260.0,
			"ceiling_y": -540.0,
			"max_ants": 0, "max_total_ants": 0, "max_eggs": 0,
			"default_spawn": Vector2(28980.0, 70.0),
			"beach_mobs": {
				"shroom": {"count": 3, "surfaces": ["Floor_GladeCenter", "Bough_West", "Bough_East"]},
				"stump": {"count": 4, "surfaces": ["Floor_GladeCenter", "Bough_MidHigh", "Bough_Canopy"]},
			},
		},
		"CanopyTrail": {
			"region_name": "Victoria Island",
			"map_display_name": "Canopy Trail",
			"biome": "forest",
			"is_town": false,
			"origin_x": 40000.0,
			"left_wall_x": 38740.0,
			"right_wall_x": 41260.0,
			"ceiling_y": -540.0,
			"max_ants": 0, "max_total_ants": 0, "max_eggs": 0,
			"default_spawn": Vector2(38980.0, 70.0),
			"beach_mobs": {
				"stump": {"count": 4, "surfaces": ["Floor_Main", "Bridge_West", "Bridge_Center"]},
				"boar": {"count": 3, "surfaces": ["Floor_Main", "Bridge_East", "Ledge_HighPass"]},
			},
		},
		"RedrockCanyon": {
			"region_name": "Victoria Island",
			"map_display_name": "Redrock Canyon",
			"biome": "canyon",
			"is_town": false,
			"origin_x": 50000.0,
			"left_wall_x": 48740.0,
			"right_wall_x": 51260.0,
			"ceiling_y": -560.0,
			"max_ants": 0, "max_total_ants": 0, "max_eggs": 0,
			"default_spawn": Vector2(50980.0, 70.0),
			"beach_mobs": {
				"stump": {"count": 3, "surfaces": ["Floor_Gorge", "Crag_West", "Crag_East"]},
				"boar": {"count": 5, "surfaces": ["Floor_Gorge", "Crag_West", "Crag_East", "Crag_HighRidge"]},
			},
		},
		"DuskOutskirts": {
			"region_name": "Victoria Island",
			"map_display_name": "Dusk Outskirts",
			"biome": "twilight",
			"is_town": false,
			"origin_x": 60000.0,
			"left_wall_x": 58740.0,
			"right_wall_x": 61260.0,
			"ceiling_y": -540.0,
			"max_ants": 0, "max_total_ants": 0, "max_eggs": 0,
			"default_spawn": Vector2(58980.0, 70.0),
			"beach_mobs": {
				"slime": {"count": 3, "surfaces": ["Floor_Marsh", "Deck_West"]},
				"octo": {"count": 5, "surfaces": ["Floor_Marsh", "Deck_West", "Deck_East", "Deck_Upper"]},
			},
		},
		"CrossroadBasin": {
			"region_name": "Victoria Island",
			"map_display_name": "Crossroad Basin",
			"biome": "crossroads",
			"is_town": false,
			"origin_x": 65000.0,
			"left_wall_x": 63740.0,
			"right_wall_x": 66260.0,
			"ceiling_y": -540.0,
			"max_ants": 0, "max_total_ants": 0, "max_eggs": 0,
			"default_spawn": Vector2(64020.0, 70.0),
			"beach_mobs": {
				"shroom": {"count": 3, "surfaces": ["Floor_Basin", "Ledge_MidWest"]},
				"boar": {"count": 3, "surfaces": ["Floor_Basin", "Ledge_MidEast", "Overlook_East"]},
				"octo": {"count": 3, "surfaces": ["Ledge_MidWest", "Overlook_West", "Ledge_CenterArch"]},
			},
		},
	}


static func build_all_zones(world_map: Node2D, zones_container: Node2D) -> void:
	if not zones_container:
		return
	var configs: Dictionary = get_zone_configs()
	for zname in configs.keys():
		if zones_container.has_node(zname):
			continue
		var cfg: Dictionary = configs[zname]
		var biome: String = str(cfg.get("biome", "meadow"))
		var ox: float = float(cfg["origin_x"])
		var zroot := _create_zone_shell(zones_container, zname, ox, cfg["default_spawn"])
		_add_zone_boundary_walls(zroot, float(cfg["left_wall_x"]) - ox, float(cfg["right_wall_x"]) - ox)

		match zname:
			"PortBreeze":
				_build_port_breeze(zroot, biome)
			"BreezeMeadow":
				_build_breeze_meadow(zroot, biome)
			"Cloverton":
				_build_cloverton(zroot, biome)
			"CloverHuntingGround":
				_build_clover_hunting_ground(zroot, biome)
			"SunkenWoods":
				_build_sunken_woods(zroot, biome)
			"Elderwood":
				_build_elderwood(zroot, biome)
			"CanopyTrail":
				_build_canopy_trail(zroot, biome)
			"Cinderholm":
				_build_cinderholm(zroot, biome)
			"RedrockCanyon":
				_build_redrock_canyon(zroot, biome)
			"Shadowport":
				_build_shadowport(zroot, biome)
			"DuskOutskirts":
				_build_dusk_outskirts(zroot, biome)
			"CrossroadBasin":
				_build_crossroad_basin(zroot, biome)
			"Deephollow":
				_build_deephollow(zroot, biome)


static func _create_zone_shell(zones_container: Node2D, zname: String, origin_x: float, world_spawn: Vector2) -> Node2D:
	var zroot := Node2D.new()
	zroot.name = zname
	zroot.position = Vector2(origin_x, 0.0)
	zones_container.add_child(zroot)

	var sp := Marker2D.new()
	sp.name = "ZoneSpawnPoint"
	sp.position = Vector2(world_spawn.x - origin_x, world_spawn.y)
	zroot.add_child(sp)

	var layout := Node2D.new()
	layout.name = "MapLayout"
	zroot.add_child(layout)
	for sub in ["Platforms", "Climbables", "Props", "NPCs", "Portals"]:
		var n := Node2D.new()
		n.name = sub
		layout.add_child(n)
	return zroot


static func _add_zone_boundary_walls(zroot: Node2D, local_left_x: float, local_right_x: float) -> void:
	for wx in [local_left_x, local_right_x]:
		var wall := StaticBody2D.new()
		wall.position = Vector2(wx, -140.0)
		var col := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(80.0, 1200.0)
		col.shape = rect
		wall.add_child(col)
		zroot.add_child(wall)


static func _plat(zroot: Node2D, pname: String, pos: Vector2, style: int, width: float, one_way: bool, spawnable: bool, biome: String) -> void:
	var p := PLAT_SCENE.instantiate()
	p.name = pname
	p.position = pos
	p.style = style
	p.platform_width = width
	p.one_way = one_way
	p.is_spawn_surface = spawnable
	var pal: Dictionary = BIOME_PALETTES.get(biome, BIOME_PALETTES["meadow"])
	var base_st: int = style - 5 if style >= 5 else style
	if base_st == 2 or base_st == 3 or base_st == 4:
		p.modulate = pal["ground"]
	elif base_st == 1:
		p.modulate = pal["dock"]
	else:
		p.modulate = pal["ledge"]
	zroot.get_node("MapLayout/Platforms").add_child(p)


static func _climb(zroot: Node2D, cname: String, pos: Vector2, is_rope: bool, height: float) -> void:
	var c := CLIMB_SCENE.instantiate()
	c.name = cname
	c.position = pos
	c.is_rope = is_rope
	c.climb_height = height
	zroot.get_node("MapLayout/Climbables").add_child(c)


static func _prop(zroot: Node2D, pname: String, pos: Vector2, kind: int, sc: float, flip: bool = false, biome: String = "coastal") -> void:
	var pr := PROP_SCENE.instantiate()
	pr.name = pname
	pr.position = pos
	pr.prop_kind = kind
	pr.prop_scale = sc
	pr.flip_h = flip
	var pal: Dictionary = BIOME_PALETTES.get(biome, BIOME_PALETTES["coastal"])
	pr.modulate = pal["prop"]
	zroot.get_node("MapLayout/Props").add_child(pr)


static func _npc(zroot: Node2D, nname: String, pos: Vector2, nid: String, disp_name: String, title: String, sheet: String, vendor: bool = false, flip: bool = false) -> void:
	var n := NPC_SCENE.instantiate()
	n.name = nname
	n.position = pos
	n.npc_id = nid
	n.npc_name = disp_name
	n.npc_title = title
	n.sprite_sheet_path = sheet
	n.is_vendor = vendor
	n.flip_h = flip
	zroot.get_node("MapLayout/NPCs").add_child(n)


static func _portal(zroot: Node2D, pname: String, pos: Vector2, label: String, target_zone: String, target_pos: Vector2, is_exit: bool = true) -> void:
	var pt := PORTAL_SCENE.instantiate()
	pt.name = pname
	pt.position = pos
	pt.portal_label = label
	pt.target_zone_name = target_zone
	pt.target_spawn_pos = target_pos
	pt.is_exit_portal = is_exit
	zroot.get_node("MapLayout/Portals").add_child(pt)


# ==============================================================================
# 1. PORT BREEZE HARBOR (Town — Lith Harbor analog, Coastal Arrival Port)
# ==============================================================================
static func _build_port_breeze(z: Node2D, b: String) -> void:
	_plat(z, "Floor_HarborPromenade", Vector2(0, 140), 7, 2480.0, false, false, b)
	_plat(z, "Dock_WestBoardwalk", Vector2(-560, 32), 6, 480.0, true, false, b)
	_plat(z, "Dock_LighthouseDeck", Vector2(-380, -80), 6, 360.0, true, false, b)
	_plat(z, "Dock_MarketTerrace", Vector2(220, 32), 6, 460.0, true, false, b)
	_plat(z, "Ledge_EastLookout", Vector2(760, 40), 5, 300.0, true, false, b)

	_climb(z, "Ladder_WestPier", Vector2(-680, 32), false, 80.0)
	_climb(z, "Rope_Lighthouse", Vector2(-460, -80), true, 84.0)
	_climb(z, "Ladder_MarketDeck", Vector2(120, 32), false, 80.0)
	_climb(z, "Rope_EastLookout", Vector2(740, 40), true, 74.0)

	# Varied-scale coastal harbor props
	_prop(z, "Palm_West", Vector2(-940, 140), 10, 1.85, false, b)
	_prop(z, "Crates_Dock1", Vector2(-840, 140), 18, 1.28, false, b)
	_prop(z, "Signpost_Harbor", Vector2(-610, 140), 14, 1.15, false, b)
	_prop(z, "MarketStall_Coral", Vector2(-140, 140), 17, 1.56, false, b)
	_prop(z, "Umbrella_Harbor1", Vector2(-560, 32), 11, 1.32, false, b)
	_prop(z, "Tiki_Lighthouse", Vector2(-240, -80), 12, 1.38, false, b)
	_prop(z, "Surfboard_Harbor", Vector2(80, 140), 15, 1.18, true, b)
	_prop(z, "Umbrella_Market", Vector2(280, 32), 11, 1.48, true, b)
	_prop(z, "Palm_Center", Vector2(460, 140), 10, 1.45, true, b)
	_prop(z, "Flora_East", Vector2(680, 140), 19, 1.12, false, b)
	_prop(z, "Shells_East", Vector2(890, 140), 16, 1.34, false, b)
	_prop(z, "Tiki_EastGate", Vector2(980, 140), 12, 1.52, false, b)

	_npc(z, "NPC_GuideWren", Vector2(-760, 140), "guide_portbreeze", "Harbor Guide Wren", "Port Breeze Guide", "res://sprites/npcs/npc_brine.png", false, false)
	_npc(z, "NPC_VendorCoral", Vector2(-140, 140), "vendor_coral", "Merchant Coral", "Harbor Blit Shop", "res://sprites/npcs/npc_tilly.png", true, false)

	_portal(z, "Portal_ToSunshore", Vector2(-1080, 140), "Sail to Sunshore Island", "SunshoreBeach", Vector2(1500, 70), false)
	_portal(z, "Portal_ToBreezeMeadow", Vector2(1080, 140), "Enter Breeze Meadow", "BreezeMeadow", Vector2(13980, 70), true)
	_portal(z, "Portal_ToDuskOutskirts", Vector2(-380, -80), "Path to Dusk Outskirts", "DuskOutskirts", Vector2(58980, 70), true)


# ==============================================================================
# 2. BREEZE MEADOW (Field — Port Breeze <-> Cloverton)
# ==============================================================================
static func _build_breeze_meadow(z: Node2D, b: String) -> void:
	_plat(z, "Floor_WestEntry", Vector2(-940, 140), 7, 600.0, false, false, b)
	_plat(z, "Slope_DownValley", Vector2(-568, 140), 9, 144.0, false, false, b)
	_plat(z, "Floor_Valley", Vector2(0, 176), 7, 992.0, false, true, b)
	_plat(z, "Slope_UpEast", Vector2(568, 140), 8, 144.0, false, false, b)
	_plat(z, "Floor_EastEntry", Vector2(940, 140), 7, 600.0, false, false, b)

	_plat(z, "Ledge_WestHill", Vector2(-420, 56), 5, 340.0, true, true, b)
	_plat(z, "Ledge_SunCrest", Vector2(20, -48), 5, 380.0, true, true, b)
	_plat(z, "Ledge_EastKnoll", Vector2(460, 56), 5, 340.0, true, true, b)

	_climb(z, "Rope_WestHill", Vector2(-340, 56), true, 88.0)
	_climb(z, "Ladder_SunCrest", Vector2(0, -48), false, 80.0)
	_climb(z, "Rope_EastKnoll", Vector2(390, 56), true, 88.0)

	_prop(z, "Signpost_Meadow", Vector2(-900, 140), 14, 1.15, false, b)
	_prop(z, "Flora_1", Vector2(-740, 140), 19, 1.38, false, b)
	_prop(z, "Flora_2", Vector2(-220, 176), 19, 0.96, true, b)
	_prop(z, "Boulder_Meadow1", Vector2(240, 176), 8, 1.22, false, b)
	_prop(z, "Palm_Meadow1", Vector2(-460, 56), 10, 1.32, false, b)
	_prop(z, "Flora_Crest", Vector2(80, -48), 19, 1.24, false, b)
	_prop(z, "Mushrooms_Meadow", Vector2(490, 56), 6, 1.10, false, b)
	_prop(z, "Flora_East", Vector2(840, 140), 19, 1.54, true, b)

	_portal(z, "Portal_ToPortBreeze", Vector2(-1080, 140), "Return to Port Breeze", "PortBreeze", Vector2(10980, 70), false)
	_portal(z, "Portal_ToCloverton", Vector2(1080, 140), "Enter Cloverton Village", "Cloverton", Vector2(18980, 70), true)


# ==============================================================================
# 3. CLOVERTON VILLAGE (Town — Henesys analog, Sunny Meadow Hub)
# ==============================================================================
static func _build_cloverton(z: Node2D, b: String) -> void:
	_plat(z, "Floor_MainAvenue", Vector2(0, 140), 7, 2880.0, false, false, b)
	_plat(z, "Dock_WestPlaza", Vector2(-560, 28), 6, 460.0, true, false, b)
	_plat(z, "Dock_MarketTerrace", Vector2(160, 28), 6, 520.0, true, false, b)
	_plat(z, "Dock_UpperOverlook", Vector2(160, -84), 6, 400.0, true, false, b)
	_plat(z, "Ledge_EastGarden", Vector2(820, 36), 5, 340.0, true, false, b)

	_climb(z, "Ladder_WestPlaza", Vector2(-620, 28), false, 80.0)
	_climb(z, "Ladder_MarketTerrace", Vector2(40, 28), false, 80.0)
	_climb(z, "Rope_UpperOverlook", Vector2(280, -84), true, 82.0)
	_climb(z, "Rope_EastGarden", Vector2(780, 36), true, 76.0)

	_prop(z, "Signpost_Clover", Vector2(-1060, 140), 14, 1.20, false, b)
	_prop(z, "Flora_West1", Vector2(-920, 140), 19, 1.55, false, b)
	_prop(z, "Umbrella_Plaza1", Vector2(-560, 28), 11, 1.44, false, b)
	_prop(z, "MarketStall_Daisy", Vector2(-180, 140), 17, 1.60, false, b)
	_prop(z, "Crates_Clover", Vector2(-340, 140), 18, 1.15, false, b)
	_prop(z, "Lantern_Clover1", Vector2(40, 140), 3, 1.32, false, b)
	_prop(z, "Flora_Terrace", Vector2(260, 28), 19, 1.18, true, b)
	_prop(z, "Arch_CrossroadGate", Vector2(160, -84), 0, 1.25, false, b)
	_prop(z, "Mushrooms_Garden", Vector2(560, 140), 6, 1.42, false, b)
	_prop(z, "Flora_EastGarden", Vector2(860, 36), 19, 1.30, false, b)
	_prop(z, "Lantern_East", Vector2(1060, 140), 3, 1.40, false, b)

	_npc(z, "NPC_ElderRowan", Vector2(-740, 140), "guide_cloverton", "Elder Rowan", "Cloverton Village Guide", "res://sprites/npcs/npc_lumi.png", false, false)
	_npc(z, "NPC_VendorDaisy", Vector2(-180, 140), "vendor_daisy", "Merchant Daisy", "Meadow Blit Shop", "res://sprites/npcs/npc_tilly.png", true, false)

	_portal(z, "Portal_ToBreezeMeadow", Vector2(-1280, 140), "Enter Breeze Meadow", "BreezeMeadow", Vector2(15980, 70), false)
	_portal(z, "Portal_ToHuntingGround", Vector2(1280, 140), "Enter Clover Hunting Ground", "CloverHuntingGround", Vector2(23780, 70), true)
	_portal(z, "Portal_ToCrossroad", Vector2(160, -84), "Path to Crossroad Basin", "CrossroadBasin", Vector2(64020, 70), true)


# ==============================================================================
# 4. CLOVER HUNTING GROUND (Field — Classic 3-Tier Henesys Hunting Ground)
# ==============================================================================
static func _build_clover_hunting_ground(z: Node2D, b: String) -> void:
	_plat(z, "Floor_Tier1", Vector2(0, 140), 7, 2880.0, false, true, b)
	_plat(z, "Plat_Tier2_West", Vector2(-560, 24), 5, 760.0, true, true, b)
	_plat(z, "Plat_Tier2_East", Vector2(560, 24), 5, 760.0, true, true, b)
	_plat(z, "Plat_Tier3_Crown", Vector2(0, -92), 5, 1180.0, true, true, b)
	_plat(z, "Plat_TopPerch", Vector2(0, -204), 6, 460.0, true, true, b)

	_climb(z, "Ladder_T1W", Vector2(-760, 24), false, 84.0)
	_climb(z, "Rope_T1M", Vector2(-240, 24), true, 84.0)
	_climb(z, "Rope_T1E", Vector2(240, 24), true, 84.0)
	_climb(z, "Ladder_T1FarE", Vector2(760, 24), false, 84.0)
	_climb(z, "Ladder_T2W", Vector2(-380, -92), false, 84.0)
	_climb(z, "Rope_T2E", Vector2(380, -92), true, 84.0)
	_climb(z, "Ladder_Top", Vector2(0, -204), false, 80.0)

	_prop(z, "Signpost_HG", Vector2(-1080, 140), 14, 1.15, false, b)
	_prop(z, "Flora_HG1", Vector2(-880, 140), 19, 1.52, false, b)
	_prop(z, "Mushrooms_HG1", Vector2(-420, 24), 6, 1.32, false, b)
	_prop(z, "Boulder_HG1", Vector2(0, 140), 8, 1.62, false, b)
	_prop(z, "Flora_HG2", Vector2(440, 24), 19, 1.12, true, b)
	_prop(z, "Mushrooms_HG2", Vector2(-220, -92), 6, 1.48, true, b)
	_prop(z, "Flora_HG3", Vector2(280, -92), 19, 1.26, false, b)
	_prop(z, "Lantern_Top", Vector2(-120, -204), 3, 1.24, false, b)
	_prop(z, "Flora_HG4", Vector2(980, 140), 19, 1.65, false, b)

	_portal(z, "Portal_ToCloverton", Vector2(-1280, 140), "Return to Cloverton", "Cloverton", Vector2(21180, 70), false)
	_portal(z, "Portal_ToSunkenWoods", Vector2(1280, 140), "Enter Sunken Woods", "SunkenWoods", Vector2(28980, 70), true)


# ==============================================================================
# 5. SUNKEN WOODS (Field — Forest Glade: Cloverton <-> Elderwood & Deephollow)
# ==============================================================================
static func _build_sunken_woods(z: Node2D, b: String) -> void:
	_plat(z, "Floor_WestPath", Vector2(-940, 140), 2, 600.0, false, false, b)
	_plat(z, "Slope_DownGlade", Vector2(-568, 140), 4, 144.0, false, false, b)
	_plat(z, "Floor_GladeCenter", Vector2(0, 176), 2, 992.0, false, true, b)
	_plat(z, "Slope_UpWoods", Vector2(568, 140), 3, 144.0, false, false, b)
	_plat(z, "Floor_EastPath", Vector2(940, 140), 2, 600.0, false, false, b)

	_plat(z, "Bough_West", Vector2(-560, 32), 1, 380.0, true, true, b)
	_plat(z, "Bough_East", Vector2(560, 32), 1, 380.0, true, true, b)
	_plat(z, "Bough_MidHigh", Vector2(0, -76), 0, 520.0, true, true, b)
	_plat(z, "Bough_Canopy", Vector2(280, -188), 1, 340.0, true, true, b)

	_climb(z, "Rope_GladeW", Vector2(-460, 32), true, 108.0)
	_climb(z, "Rope_GladeE", Vector2(460, 32), true, 108.0)
	_climb(z, "Ladder_MidHigh", Vector2(-140, -76), false, 80.0)
	_climb(z, "Rope_Canopy", Vector2(200, -188), true, 82.0)

	_prop(z, "Mushrooms_W1", Vector2(-840, 140), 6, 1.65, false, b)
	_prop(z, "Lantern_GladeL", Vector2(-260, 176), 3, 1.40, false, b)
	_prop(z, "Tunnel_HollowGate", Vector2(0, 176), 2, 1.48, false, b)
	_prop(z, "Lantern_GladeR", Vector2(260, 176), 3, 1.40, false, b)
	_prop(z, "Mushrooms_W2", Vector2(-520, 32), 6, 1.18, true, b)
	_prop(z, "Tablet_Woods", Vector2(60, -76), 5, 1.36, false, b)
	_prop(z, "Boulder_Woods", Vector2(620, 32), 8, 1.42, false, b)
	_prop(z, "Mushrooms_East", Vector2(860, 140), 6, 1.50, false, b)

	_portal(z, "Portal_ToHuntingGround", Vector2(-1080, 140), "Enter Clover Hunting Ground", "CloverHuntingGround", Vector2(26180, 70), false)
	_portal(z, "Portal_ToElderwood", Vector2(1080, 140), "Enter Elderwood Canopy", "Elderwood", Vector2(33980, 70), true)
	_portal(z, "Portal_ToDeephollow", Vector2(0, 176), "Descend to Deephollow", "Deephollow", Vector2(70480, 70), true)


# ==============================================================================
# 6. ELDERWOOD CANOPY (Town — Ellinia analog, Vertical Enchanted Tree Town)
# ==============================================================================
static func _build_elderwood(z: Node2D, b: String) -> void:
	_plat(z, "Floor_RootPlaza", Vector2(0, 140), 2, 2480.0, false, false, b)
	_plat(z, "Bough_MidPlaza", Vector2(0, 20), 1, 960.0, true, false, b)
	_plat(z, "Bough_HighWest", Vector2(-340, -100), 1, 460.0, true, false, b)
	_plat(z, "Bough_HighEast", Vector2(340, -100), 1, 460.0, true, false, b)
	_plat(z, "Bough_CrownSpire", Vector2(380, -220), 1, 680.0, true, false, b)

	_climb(z, "Rope_RootW", Vector2(-340, 20), true, 88.0)
	_climb(z, "Ladder_RootE", Vector2(340, 20), false, 88.0)
	_climb(z, "Rope_HighW", Vector2(-280, -100), true, 88.0)
	_climb(z, "Ladder_HighE", Vector2(280, -100), false, 88.0)
	_climb(z, "Rope_Crown", Vector2(220, -220), true, 88.0)

	_prop(z, "Arch_ElderRoot", Vector2(-780, 140), 0, 1.52, false, b)
	_prop(z, "Mushrooms_Elder1", Vector2(-540, 140), 6, 1.78, false, b)
	_prop(z, "MarketStall_Sylph", Vector2(-180, 140), 17, 1.54, false, b)
	_prop(z, "Lantern_Elder1", Vector2(180, 140), 3, 1.46, false, b)
	_prop(z, "Mushrooms_Elder2", Vector2(640, 140), 6, 1.30, true, b)
	_prop(z, "Tablet_ElderMid", Vector2(-140, 20), 5, 1.38, false, b)
	_prop(z, "Lantern_HighW", Vector2(-420, -100), 3, 1.24, false, b)
	_prop(z, "Mushrooms_Crown", Vector2(140, -220), 6, 1.45, false, b)
	_prop(z, "Lantern_Crown", Vector2(460, -220), 3, 1.36, false, b)

	_npc(z, "NPC_VendorSylph", Vector2(-180, 140), "vendor_sylph", "Merchant Sylph", "Canopy Blit Shop", "res://sprites/npcs/npc_tilly.png", true, false)
	_npc(z, "NPC_SageFern", Vector2(160, 20), "guide_elderwood", "Sage Fern", "Elderwood Guide", "res://sprites/npcs/npc_pip.png", false, true)

	_portal(z, "Portal_ToSunkenWoods", Vector2(-1080, 140), "Enter Sunken Woods", "SunkenWoods", Vector2(30980, 70), false)
	_portal(z, "Portal_ToCanopyTrail", Vector2(620, -220), "Enter Canopy Trail", "CanopyTrail", Vector2(38980, 70), true)


# ==============================================================================
# 7. CANOPY TRAIL (Field — Elderwood <-> Cinderholm Pass)
# ==============================================================================
static func _build_canopy_trail(z: Node2D, b: String) -> void:
	_plat(z, "Floor_Main", Vector2(0, 140), 2, 2480.0, false, true, b)
	_plat(z, "Bridge_West", Vector2(-620, 28), 1, 460.0, true, true, b)
	_plat(z, "Bridge_Center", Vector2(0, -84), 1, 560.0, true, true, b)
	_plat(z, "Bridge_East", Vector2(620, 28), 0, 460.0, true, true, b)
	_plat(z, "Ledge_HighPass", Vector2(340, -192), 0, 380.0, true, true, b)

	_climb(z, "Rope_TrailW", Vector2(-560, 28), true, 82.0)
	_climb(z, "Ladder_TrailC", Vector2(-180, -84), false, 82.0)
	_climb(z, "Rope_TrailE", Vector2(560, 28), true, 82.0)
	_climb(z, "Rope_HighPass", Vector2(220, -192), true, 80.0)

	_prop(z, "Mushrooms_Trail1", Vector2(-820, 140), 6, 1.56, false, b)
	_prop(z, "Boulder_Trail1", Vector2(-280, 140), 8, 1.44, false, b)
	_prop(z, "Lantern_TrailC", Vector2(0, -84), 3, 1.32, false, b)
	_prop(z, "Boulder_Trail2", Vector2(440, 140), 8, 1.78, true, b)
	_prop(z, "Tablet_Trail", Vector2(660, 28), 5, 1.34, false, b)
	_prop(z, "Mushrooms_High", Vector2(400, -192), 6, 1.12, false, b)

	_portal(z, "Portal_ToElderwood", Vector2(-1080, 140), "Return to Elderwood", "Elderwood", Vector2(35540, -290), false)
	_portal(z, "Portal_ToCinderholm", Vector2(1080, 140), "Enter Cinderholm Mesa", "Cinderholm", Vector2(45980, 70), true)


# ==============================================================================
# 8. CINDERHOLM MESA (Town — Perion analog, Terracotta Highland Town)
# ==============================================================================
static func _build_cinderholm(z: Node2D, b: String) -> void:
	_plat(z, "Floor_BaseGorge", Vector2(0, 140), 2, 2480.0, false, false, b)
	_plat(z, "Mesa_WestTerrace", Vector2(-540, 20), 0, 520.0, true, false, b)
	_plat(z, "Mesa_EastTerrace", Vector2(540, 20), 0, 520.0, true, false, b)
	_plat(z, "Mesa_ChiefPlateau", Vector2(0, -100), 1, 680.0, true, false, b)

	_climb(z, "Ladder_CinderW", Vector2(-480, 20), false, 88.0)
	_climb(z, "Ladder_CinderE", Vector2(480, 20), false, 88.0)
	_climb(z, "Rope_ChiefW", Vector2(-260, -100), true, 88.0)
	_climb(z, "Rope_ChiefE", Vector2(260, -100), true, 88.0)

	_prop(z, "Boulder_Cinder1", Vector2(-840, 140), 8, 1.88, false, b)
	_prop(z, "Tiki_Cinder1", Vector2(-620, 140), 12, 1.48, false, b)
	_prop(z, "MarketStall_Flint", Vector2(-260, 140), 17, 1.56, false, b)
	_prop(z, "Crates_Cinder", Vector2(180, 140), 18, 1.32, false, b)
	_prop(z, "Tiki_Cinder2", Vector2(620, 140), 12, 1.48, false, b)
	_prop(z, "Boulder_Cinder2", Vector2(840, 140), 8, 1.58, true, b)
	_prop(z, "Arch_Chief", Vector2(0, -100), 0, 1.44, false, b)
	_prop(z, "Tablet_MesaW", Vector2(-580, 20), 5, 1.40, false, b)
	_prop(z, "Tablet_MesaE", Vector2(580, 20), 5, 1.24, true, b)

	_npc(z, "NPC_VendorFlint", Vector2(-260, 140), "vendor_flint", "Merchant Flint", "Highland Blit Shop", "res://sprites/npcs/npc_tilly.png", true, false)
	_npc(z, "NPC_ChiefCrag", Vector2(0, -100), "guide_cinderholm", "Chief Crag", "Cinderholm Guide", "res://sprites/npcs/npc_garrick.png", false, false)

	_portal(z, "Portal_ToRedrock", Vector2(-1080, 140), "Enter Redrock Canyon", "RedrockCanyon", Vector2(50980, 70), true)
	_portal(z, "Portal_ToCanopyTrail", Vector2(1080, 140), "Enter Canopy Trail", "CanopyTrail", Vector2(40980, 70), false)


# ==============================================================================
# 9. REDROCK CANYON (Field — Cinderholm <-> Crossroad Basin)
# ==============================================================================
static func _build_redrock_canyon(z: Node2D, b: String) -> void:
	_plat(z, "Floor_West", Vector2(-940, 140), 2, 600.0, false, false, b)
	_plat(z, "Slope_DownCanyon", Vector2(-568, 140), 4, 144.0, false, false, b)
	_plat(z, "Floor_Gorge", Vector2(0, 176), 2, 992.0, false, true, b)
	_plat(z, "Slope_UpCanyon", Vector2(568, 140), 3, 144.0, false, false, b)
	_plat(z, "Floor_East", Vector2(940, 140), 2, 600.0, false, false, b)

	_plat(z, "Crag_West", Vector2(-460, 24), 0, 440.0, true, true, b)
	_plat(z, "Crag_East", Vector2(460, 24), 0, 440.0, true, true, b)
	_plat(z, "Crag_HighRidge", Vector2(0, -92), 0, 620.0, true, true, b)

	_climb(z, "Rope_CragW", Vector2(-420, 24), true, 114.0)
	_climb(z, "Rope_CragE", Vector2(420, 24), true, 114.0)
	_climb(z, "Ladder_Ridge", Vector2(0, -92), false, 84.0)

	_prop(z, "Boulder_RC1", Vector2(-780, 140), 8, 1.92, false, b)
	_prop(z, "Boulder_RC2", Vector2(-180, 176), 8, 1.28, true, b)
	_prop(z, "Tiki_RC1", Vector2(220, 176), 12, 1.44, false, b)
	_prop(z, "Boulder_RC3", Vector2(-500, 24), 8, 1.15, false, b)
	_prop(z, "Tablet_Ridge", Vector2(120, -92), 5, 1.42, false, b)
	_prop(z, "Boulder_RC4", Vector2(820, 140), 8, 1.68, false, b)

	_portal(z, "Portal_ToCrossroad", Vector2(-1080, 140), "Enter Crossroad Basin", "CrossroadBasin", Vector2(65980, 70), true)
	_portal(z, "Portal_ToCinderholm", Vector2(1080, 140), "Return to Cinderholm", "Cinderholm", Vector2(44020, 70), false)


# ==============================================================================
# 10. SHADOWPORT SKYLINE (Town — Kerning City analog, Twilight Urban Hub)
# ==============================================================================
static func _build_shadowport(z: Node2D, b: String) -> void:
	_plat(z, "Floor_StreetPromenade", Vector2(0, 140), 2, 2480.0, false, false, b)
	_plat(z, "Overpass_West", Vector2(-460, 22), 1, 560.0, true, false, b)
	_plat(z, "Overpass_East", Vector2(460, 22), 1, 560.0, true, false, b)
	_plat(z, "Rooftop_Skyline", Vector2(0, -96), 1, 740.0, true, false, b)

	_climb(z, "Ladder_StreetW", Vector2(-540, 22), false, 86.0)
	_climb(z, "Ladder_StreetE", Vector2(540, 22), false, 86.0)
	_climb(z, "Rope_SkylineW", Vector2(-240, -96), true, 86.0)
	_climb(z, "Ladder_SkylineE", Vector2(240, -96), false, 86.0)

	_prop(z, "Lantern_SP1", Vector2(-840, 140), 3, 1.52, false, b)
	_prop(z, "Crates_SP1", Vector2(-580, 140), 18, 1.42, false, b)
	_prop(z, "Tunnel_Subway", Vector2(-160, 140), 2, 1.56, false, b)
	_prop(z, "MarketStall_Jinx", Vector2(240, 140), 17, 1.54, false, b)
	_prop(z, "Lantern_SP2", Vector2(760, 140), 3, 1.48, false, b)
	_prop(z, "Signpost_SP", Vector2(-420, 22), 14, 1.18, false, b)
	_prop(z, "Crates_SP2", Vector2(460, 22), 18, 1.16, true, b)
	_prop(z, "Lantern_Roof1", Vector2(-200, -96), 3, 1.28, false, b)
	_prop(z, "Lantern_Roof2", Vector2(200, -96), 3, 1.28, false, b)

	_npc(z, "NPC_ScoutShade", Vector2(-220, 22), "guide_shadowport", "Scout Shade", "Shadowport Guide", "res://sprites/npcs/npc_kori.png", false, false)
	_npc(z, "NPC_VendorJinx", Vector2(240, 140), "vendor_jinx", "Merchant Jinx", "Skyline Blit Shop", "res://sprites/npcs/npc_tilly.png", true, false)

	_portal(z, "Portal_ToDuskOutskirts", Vector2(-1080, 140), "Enter Dusk Outskirts", "DuskOutskirts", Vector2(60980, 70), false)
	_portal(z, "Portal_ToCrossroad", Vector2(1080, 140), "Enter Crossroad Basin", "CrossroadBasin", Vector2(64060, -154), true)


# ==============================================================================
# 11. DUSK OUTSKIRTS (Field — Port Breeze <-> Shadowport Twilight Marsh)
# ==============================================================================
static func _build_dusk_outskirts(z: Node2D, b: String) -> void:
	_plat(z, "Floor_Marsh", Vector2(0, 140), 2, 2480.0, false, true, b)
	_plat(z, "Deck_West", Vector2(-560, 26), 6, 480.0, true, true, b)
	_plat(z, "Deck_East", Vector2(560, 26), 6, 480.0, true, true, b)
	_plat(z, "Deck_Upper", Vector2(0, -86), 1, 620.0, true, true, b)

	_climb(z, "Ladder_MarshW", Vector2(-520, 26), false, 84.0)
	_climb(z, "Rope_MarshE", Vector2(520, 26), true, 84.0)
	_climb(z, "Rope_MarshUp", Vector2(0, -86), true, 84.0)

	_prop(z, "Lantern_Dusk1", Vector2(-840, 140), 3, 1.38, false, b)
	_prop(z, "Mushrooms_Dusk1", Vector2(-360, 140), 6, 1.58, false, b)
	_prop(z, "Crates_Dusk", Vector2(160, 140), 18, 1.24, false, b)
	_prop(z, "Lantern_Dusk2", Vector2(820, 140), 3, 1.44, false, b)
	_prop(z, "Mushrooms_Dusk2", Vector2(-540, 26), 6, 1.16, true, b)
	_prop(z, "Boulder_Dusk", Vector2(580, 26), 8, 1.32, false, b)
	_prop(z, "Lantern_DuskUp", Vector2(-180, -86), 3, 1.26, false, b)

	_portal(z, "Portal_ToPortBreeze", Vector2(-1080, 140), "Return to Port Breeze", "PortBreeze", Vector2(9660, -150), false)
	_portal(z, "Portal_ToShadowport", Vector2(1080, 140), "Enter Shadowport Skyline", "Shadowport", Vector2(54020, 70), true)


# ==============================================================================
# 12. CROSSROAD BASIN (Field — Central 4-Way Hub of Victoria Island!)
# ==============================================================================
static func _build_crossroad_basin(z: Node2D, b: String) -> void:
	_plat(z, "Floor_West", Vector2(-940, 140), 7, 600.0, false, false, b)
	_plat(z, "Slope_DownBasin", Vector2(-568, 140), 9, 144.0, false, false, b)
	_plat(z, "Floor_Basin", Vector2(0, 176), 7, 992.0, false, true, b)
	_plat(z, "Slope_UpBasin", Vector2(568, 140), 8, 144.0, false, false, b)
	_plat(z, "Floor_East", Vector2(940, 140), 7, 600.0, false, false, b)

	_plat(z, "Ledge_MidWest", Vector2(-520, 28), 5, 420.0, true, true, b)
	_plat(z, "Ledge_MidEast", Vector2(520, 28), 5, 420.0, true, true, b)
	_plat(z, "Overlook_West", Vector2(-880, -84), 6, 440.0, true, true, b)
	_plat(z, "Ledge_CenterArch", Vector2(0, -84), 1, 520.0, true, true, b)
	_plat(z, "Overlook_East", Vector2(820, -84), 0, 380.0, true, true, b)

	_climb(z, "Ladder_BasinW", Vector2(-460, 28), false, 110.0)
	_climb(z, "Ladder_BasinE", Vector2(460, 28), false, 110.0)
	_climb(z, "Rope_OverlookW", Vector2(-720, -84), true, 84.0)
	_climb(z, "Rope_CenterArch", Vector2(-120, -84), true, 84.0)
	_climb(z, "Rope_OverlookE", Vector2(680, -84), true, 84.0)

	_prop(z, "Signpost_CrossW", Vector2(-860, 140), 14, 1.24, false, b)
	_prop(z, "Tunnel_ToDeep", Vector2(0, 176), 2, 1.56, false, b)
	_prop(z, "Lantern_BasinL", Vector2(-220, 176), 3, 1.36, false, b)
	_prop(z, "Lantern_BasinR", Vector2(220, 176), 3, 1.36, false, b)
	_prop(z, "Flora_Cross1", Vector2(820, 140), 19, 1.48, false, b)
	_prop(z, "Tablet_CrossCenter", Vector2(0, -84), 5, 1.46, false, b)
	_prop(z, "Boulder_CrossE", Vector2(860, -84), 8, 1.26, false, b)

	_portal(z, "Portal_ToCloverton", Vector2(-1080, 140), "Path to Cloverton", "Cloverton", Vector2(20160, -154), false)
	_portal(z, "Portal_ToShadowport", Vector2(-940, -84), "Path to Shadowport", "Shadowport", Vector2(55980, 70), true)
	_portal(z, "Portal_ToRedrock", Vector2(1080, 140), "Enter Redrock Canyon", "RedrockCanyon", Vector2(49020, 70), true)
	_portal(z, "Portal_ToDeephollow", Vector2(0, 176), "Descend to Deephollow", "Deephollow", Vector2(69020, 70), true)


# ==============================================================================
# 13. DEEPHOLLOW SANCTUARY (Town — Sleepywood analog, Subterranean Hub)
# ==============================================================================
static func _build_deephollow(z: Node2D, b: String) -> void:
	_plat(z, "Floor_Sanctuary", Vector2(0, 140), 2, 2480.0, false, false, b)
	_plat(z, "Terrace_West", Vector2(-520, 22), 1, 440.0, true, false, b)
	_plat(z, "Terrace_East", Vector2(520, 22), 1, 440.0, true, false, b)
	_plat(z, "Altar_Crystal", Vector2(0, -96), 0, 560.0, true, false, b)

	_climb(z, "Ladder_DeepW", Vector2(-460, 22), false, 86.0)
	_climb(z, "Ladder_DeepE", Vector2(460, 22), false, 86.0)
	_climb(z, "Rope_Altar", Vector2(0, -96), true, 86.0)

	_prop(z, "Arch_DeepW", Vector2(-820, 140), 0, 1.48, false, b)
	_prop(z, "Mushrooms_Deep1", Vector2(-560, 140), 6, 1.82, false, b)
	_prop(z, "MarketStall_Moss", Vector2(-140, 140), 17, 1.56, false, b)
	_prop(z, "Lantern_Deep1", Vector2(20, 140), 3, 1.46, false, b)
	_prop(z, "Mushrooms_Deep2", Vector2(360, 140), 6, 1.24, true, b)
	_prop(z, "Arch_AntDungeon", Vector2(960, 140), 0, 1.62, false, b)
	_prop(z, "Tablet_Altar", Vector2(0, -96), 5, 1.58, false, b)
	_prop(z, "Lantern_AltarL", Vector2(-190, -96), 3, 1.32, false, b)
	_prop(z, "Lantern_AltarR", Vector2(190, -96), 3, 1.32, false, b)
	_prop(z, "Mushrooms_Deep3", Vector2(-560, 22), 6, 1.30, false, b)

	_npc(z, "NPC_VendorMoss", Vector2(-140, 140), "vendor_moss", "Merchant Moss", "Sanctuary Blit Shop", "res://sprites/npcs/npc_tilly.png", true, false)
	_npc(z, "NPC_KeeperUmbra", Vector2(180, 140), "guide_deephollow", "Keeper Umbra", "Deephollow Guide", "res://sprites/npcs/npc_lumi.png", false, true)

	_portal(z, "Portal_ToCrossroad", Vector2(-1080, 140), "Ascend to Crossroad Basin", "CrossroadBasin", Vector2(65000, 106), false)
	_portal(z, "Portal_ToSunkenWoods", Vector2(480, 140), "Ascend to Sunken Woods", "SunkenWoods", Vector2(30000, 106), false)
	_portal(z, "Portal_ToAntTunnel", Vector2(1080, 140), "Enter Payon Ant Tunnel I", "PayonAntTunnel", Vector2(3960, 70), true)
