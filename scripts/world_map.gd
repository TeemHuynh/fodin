extends Node2D

const LADDER_SCRIPT = preload("res://scripts/ladder.gd")

const TEX_PLATFORM = preload("res://sprites/ant_hell/platform_sandstone.png")
const TEX_GROUND = preload("res://sprites/ant_hell/ground_sandstone.png")
const TEX_WALL = preload("res://sprites/ant_hell/wall_sandstone.png")
const TEX_LADDER = preload("res://sprites/ant_hell/ladder_mine.png")
const TEX_ROPE = preload("res://sprites/ant_hell/rope_desert.png")
const TEX_EGGS = preload("res://sprites/ant_hell/prop_ant_eggs.png")
const TEX_RIBCAGE = preload("res://sprites/ant_hell/prop_ribcage.png")
const TEX_TUNNEL = preload("res://sprites/ant_hell/prop_tunnel.png")
const TEX_TORCH = preload("res://sprites/ant_hell/prop_torch.png")
const TEX_STALACTITE = preload("res://sprites/ant_hell/prop_stalactite.png")
const TEX_SIGNPOST = preload("res://sprites/ant_hell/prop_signpost.png")
const TEX_ROCK = preload("res://sprites/ant_hell/prop_rock_mound.png")
const TEX_PILLAR = preload("res://sprites/ant_hell/prop_pillar.png")
const TEX_BG_FAR = preload("res://sprites/ant_hell/bg_cavern_far.png")

@export var player_scene: PackedScene = preload("res://scenes/player.tscn")
@export var ant_scene: PackedScene = preload("res://scenes/ant.tscn")
@export var max_ants: int = 10
@export var edge_margin: float = 34.0  # Keeps ants from spawning right on a ledge
@export var ant_half_height: float = 15.0

@onready var players_container: Node2D = $Players
@onready var enemies_container: Node2D = $Enemies

var _ant_counter: int = 0
var _torch_glows: Array[Polygon2D] = []
var _torch_phases: Array[float] = []
var _flicker_time: float = 0.0


func _ready() -> void:
	_build_ant_hell_cavern()

	if not multiplayer.is_server():
		return

	NetworkManager.player_connected.connect(_spawn_player)
	NetworkManager.player_disconnected.connect(_despawn_player)

	for peer_id in multiplayer.get_peers():
		_spawn_player(peer_id)

	for i in range(max_ants):
		_spawn_ant_random()


func _process(delta: float) -> void:
	if _torch_glows.is_empty():
		return
	_flicker_time += delta
	for i in range(_torch_glows.size()):
		var glow: Polygon2D = _torch_glows[i]
		if not is_instance_valid(glow):
			continue
		var phase: float = _torch_phases[i]
		var pulse: float = 0.88 + 0.12 * sin(_flicker_time * 7.5 + phase) + 0.06 * cos(_flicker_time * 13.0 + phase * 1.7)
		glow.scale = Vector2(pulse, pulse)
		glow.color.a = 0.18 + 0.06 * sin(_flicker_time * 9.0 + phase)


# --- RAGNAROK ONLINE: ANT HELL CAVERN BUILDER ---

func _build_ant_hell_cavern() -> void:
	var env := Node2D.new()
	env.name = "AntHellEnvironment"
	add_child(env)
	move_child(env, 0)

	# 1. Deep Morroc Subterranean Parallax Cavern Backdrop
	_build_parallax_cavern(env)

	# 2. Warm Desert Sunbeam Shafts streaming from ceiling sinkholes
	_build_sunbeams(env)

	# 3. Main Subterranean Cavern Floor (top surface at y = 190, x = -1220..+1220)
	_build_cavern_ground(env, 0.0, 190.0, 2440.0)

	# 4. Left & Right Sandstone Boundary Walls + Rocky Ceiling Cap
	_build_boundary_wall(env, -1260.0, -180.0, 80.0, 1100.0)
	_build_boundary_wall(env,  1260.0, -180.0, 80.0, 1100.0)
	_build_ceiling_crust(env, -1260.0, 1260.0, -590.0)

	# 5. Multi-Tier Terraced Sandstone Hunting Platforms (one-way, MapleStory x RO Ant Hell!)
	# [center_x, top_y, width, is_spawn_surface]
	var platforms: Array = [
		# Tier 0.5: Stepping-stone sandstone rocks (jumpable straight from floor)
		[-310.0,  122.0, 136.0, false],
		[ 310.0,  122.0, 136.0, false],
		# Tier 1: Lower Terraces
		[-740.0,   48.0, 640.0, true],
		[   0.0,   42.0, 460.0, true],
		[ 740.0,   48.0, 640.0, true],
		# Tier 2: Mid Cavern Galleries & Central Ant Nest Arch
		[-840.0, -105.0, 560.0, true],
		[   0.0, -115.0, 780.0, true],
		[ 840.0, -105.0, 560.0, true],
		# Tier 3: Upper Sun-Shaft Overlooks
		[-580.0, -260.0, 580.0, true],
		[ 580.0, -260.0, 580.0, true],
		# Tier 4: Sunlit Queen's Alcove (crown terrace)
		[   0.0, -410.0, 480.0, true],
	]
	for p in platforms:
		_add_sandstone_platform(env, p[0], p[1], p[2], p[3])

	# 6. Background Props (Ant Burrow Tunnels, Eggs, Fossils, Boulders, Signpost, Torches, Stalactites)
	_populate_ant_hell_props(env)

	# 7. Climbable Wooden Mine Ladders & Hanging Braided Desert Ropes
	# [x, top_y, bottom_y, kind ("ladder" or "rope")]
	var climbables: Array = [
		# Floor <-> Tier 1
		[-860.0,   48.0, 190.0, "ladder"],
		[-520.0,   48.0, 190.0, "rope"],
		[ -40.0,   42.0, 190.0, "ladder"],
		[ 520.0,   48.0, 190.0, "rope"],
		[ 860.0,   48.0, 190.0, "ladder"],
		# Tier 1 <-> Tier 2
		[-960.0, -105.0,  48.0, "rope"],
		[-150.0, -115.0,  42.0, "ladder"],
		[ 160.0, -115.0,  42.0, "rope"],
		[ 960.0, -105.0,  48.0, "ladder"],
		# Tier 2 <-> Tier 3
		[-680.0, -260.0, -105.0, "ladder"],
		[-330.0, -260.0, -115.0, "rope"],
		[ 330.0, -260.0, -115.0, "rope"],
		[ 680.0, -260.0, -105.0, "ladder"],
		# Tier 4 Crown Alcove <-> Central Arch (long dramatic ropes passing beside Tier 3!)
		[-175.0, -410.0, -115.0, "rope"],
		[ 175.0, -410.0, -115.0, "rope"],
	]
	for c in climbables:
		_add_climbable(env, c[0], c[1], c[2], c[3])

	# 8. Subtle drifting golden desert dust motes inside the cavern
	_build_dust_particles(env)


func _build_parallax_cavern(parent: Node2D) -> void:
	var pbg := ParallaxBackground.new()
	pbg.layer = -10
	parent.add_child(pbg)

	# Solid warm-dark cavern base color fill so edges never show default grey clear color
	var bg_fill_layer := ParallaxLayer.new()
	bg_fill_layer.motion_scale = Vector2.ZERO
	pbg.add_child(bg_fill_layer)
	var bg_rect := ColorRect.new()
	bg_rect.position = Vector2(-2400.0, -1400.0)
	bg_rect.size = Vector2(4800.0, 2800.0)
	bg_rect.color = Color(0.14, 0.08, 0.06, 1.0)
	bg_fill_layer.add_child(bg_rect)

	# Far tiled Morroc subterranean canyon backdrop
	var far_layer := ParallaxLayer.new()
	far_layer.motion_scale = Vector2(0.24, 0.16)
	far_layer.motion_mirroring = Vector2(1024.0, 0.0)
	pbg.add_child(far_layer)

	var far_spr := Sprite2D.new()
	far_spr.texture = TEX_BG_FAR
	far_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	far_spr.centered = false
	far_spr.scale = Vector2(2.0, 2.3)
	far_spr.position = Vector2(-512.0, -560.0)
	far_layer.add_child(far_spr)

	# Mid-distance carved sandstone rock pillars
	var mid_layer := ParallaxLayer.new()
	mid_layer.motion_scale = Vector2(0.52, 0.32)
	mid_layer.motion_mirroring = Vector2(1280.0, 0.0)
	pbg.add_child(mid_layer)

	for px in [-520.0, -140.0, 260.0, 580.0]:
		var pil := Sprite2D.new()
		pil.texture = TEX_PILLAR
		pil.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pil.scale = Vector2(2.2, 4.4)
		pil.position = Vector2(px, -110.0)
		pil.modulate = Color(0.56, 0.42, 0.34, 0.85)
		mid_layer.add_child(pil)


func _build_sunbeams(parent: Node2D) -> void:
	var beams_root := Node2D.new()
	beams_root.name = "Sunbeams"
	beams_root.z_index = -3
	parent.add_child(beams_root)

	# Dramatic diagonal desert sunbeams pouring through ceiling sinkholes!
	var beam_specs: Array = [
		[-720.0, 120.0, 220.0, 0.08],
		[ -30.0, 180.0, 320.0, 0.12],
		[ 680.0, 130.0, 230.0, 0.08],
	]
	for b in beam_specs:
		var cx: float = b[0]
		var top_w: float = b[1]
		var bot_w: float = b[2]
		var alpha: float = b[3]
		var poly := Polygon2D.new()
		poly.polygon = PackedVector2Array([
			Vector2(cx - top_w * 0.5, -590.0),
			Vector2(cx + top_w * 0.5, -590.0),
			Vector2(cx + bot_w * 0.5 + 95.0, 210.0),
			Vector2(cx - bot_w * 0.5 + 45.0, 210.0),
		])
		poly.color = Color(1.0, 0.84, 0.48, alpha)
		beams_root.add_child(poly)


func _build_cavern_ground(parent: Node2D, center_x: float, top_y: float, width: float) -> void:
	var ground := StaticBody2D.new()
	ground.name = "Ground"
	ground.position = Vector2(center_x, top_y)
	ground.add_to_group("spawn_surfaces")
	parent.add_child(ground)

	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, 40.0)
	col.shape = rect
	col.position = Vector2(0.0, 20.0)
	ground.add_child(col)

	# Deep sandstone floor texture repeating seamlessly horizontally
	var spr := Sprite2D.new()
	spr.texture = TEX_GROUND
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	spr.region_enabled = true
	spr.region_rect = Rect2(0.0, 0.0, width / 1.5, 96.0)
	spr.scale = Vector2(1.5, 1.5)
	spr.position = Vector2(0.0, 72.0)
	spr.z_index = 2
	ground.add_child(spr)

	# Solid subterranean bedrock apron extending down below floor so camera never sees void
	var apron := ColorRect.new()
	apron.position = Vector2(-width * 0.5 - 120.0, 140.0)
	apron.size = Vector2(width + 240.0, 480.0)
	apron.color = Color(0.16, 0.086, 0.062, 1.0)
	apron.z_index = 1
	ground.add_child(apron)


func _build_boundary_wall(parent: Node2D, cx: float, cy: float, w: float, h: float) -> void:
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


func _build_ceiling_crust(parent: Node2D, x_min: float, x_max: float, ceil_y: float) -> void:
	var ceil_rect := ColorRect.new()
	ceil_rect.position = Vector2(x_min - 200.0, ceil_y - 360.0)
	ceil_rect.size = Vector2((x_max - x_min) + 400.0, 360.0)
	ceil_rect.color = Color(0.11, 0.055, 0.045, 1.0)
	ceil_rect.z_index = 4
	parent.add_child(ceil_rect)

	# Jagged hanging sandstone stalactites lining the cavern ceiling!
	var x: float = x_min + 40.0
	var idx: int = 0
	while x < x_max - 40.0:
		# Leave tiny light-shaft openings near x = -720, -30, +680
		if absf(x + 720.0) > 65.0 and absf(x + 30.0) > 85.0 and absf(x - 680.0) > 65.0:
			var stal := Sprite2D.new()
			stal.texture = TEX_STALACTITE
			stal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			var sc: float = 1.65 if (idx % 2 == 0) else 2.0
			stal.scale = Vector2(sc if idx % 3 != 0 else -sc, sc)
			stal.position = Vector2(x, ceil_y + (24.0 * sc) - 6.0)
			stal.z_index = 3
			parent.add_child(stal)
		x += 108.0
		idx += 1


func _add_sandstone_platform(parent: Node2D, cx: float, top_y: float, width: float, is_spawn_surface: bool) -> void:
	var body := StaticBody2D.new()
	body.position = Vector2(cx, top_y)
	if is_spawn_surface:
		body.add_to_group("spawn_surfaces")
	parent.add_child(body)

	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, 20.0)
	col.shape = rect
	col.position = Vector2(0.0, 10.0)
	col.one_way_collision = true
	body.add_child(col)

	# Seamlessly tiled Morroc sandstone ledge (top sand edge aligns flush with y=0!)
	var spr := Sprite2D.new()
	spr.texture = TEX_PLATFORM
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	spr.region_enabled = true
	spr.region_rect = Rect2(0.0, 0.0, width / 1.5, 32.0)
	spr.scale = Vector2(1.5, 1.5)
	spr.position = Vector2(0.0, 24.0)
	spr.z_index = 2
	body.add_child(spr)


func _add_climbable(parent: Node2D, x_pos: float, top_y: float, bottom_y: float, kind: String) -> void:
	var climb_h: float = maxf(64.0, bottom_y - top_y)
	var mid_y: float = (top_y + bottom_y) * 0.5

	var area := Area2D.new()
	area.name = ("Rope_%d" if kind == "rope" else "Ladder_%d") % int(absf(x_pos))
	area.position = Vector2(x_pos, mid_y)
	area.collision_layer = 0
	area.collision_mask = 2
	area.set_script(LADDER_SCRIPT)
	parent.add_child(area)

	# Slightly extend collision top above the upper ledge so pressing Down on top grabs immediately!
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(28.0 if kind == "ladder" else 22.0, climb_h + 14.0)
	col.shape = rect
	col.position = Vector2(0.0, -3.0)
	area.add_child(col)

	var tex: Texture2D = TEX_ROPE if kind == "rope" else TEX_LADDER
	var sc: float = 1.5
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	spr.region_enabled = true
	spr.region_rect = Rect2(0.0, 0.0, float(tex.get_width()), (climb_h + 6.0) / sc)
	spr.scale = Vector2(sc, sc)
	spr.position = Vector2(0.0, 0.0)
	spr.z_index = 4
	area.add_child(spr)


func _populate_ant_hell_props(parent: Node2D) -> void:
	var props := Node2D.new()
	props.name = "CavernProps"
	props.z_index = 1
	parent.add_child(props)

	# Background Ant Burrow Tunnels carved into cavern walls behind platforms
	for t in [
		Vector2(-1060.0, 190.0), Vector2(-690.0, 190.0), Vector2(700.0, 190.0), Vector2(1050.0, 190.0),
		Vector2(-790.0, -105.0), Vector2(0.0, -115.0), Vector2(820.0, -105.0),
		Vector2(0.0, -410.0),
	]:
		_place_prop(props, TEX_TUNNEL, t, 1.8, false, 0)

	# Iconic RO Ant Hell Egg Clusters nestled on every tier!
	for e in [
		[Vector2(-980.0, 190.0), 1.45, false],
		[Vector2(-220.0, 190.0), 1.35, true],
		[Vector2( 660.0, 190.0), 1.55, false],
		[Vector2(-640.0,  48.0), 1.35, false],
		[Vector2( 630.0,  48.0), 1.45, true],
		[Vector2(-240.0, -115.0), 1.45, false],
		[Vector2( 250.0, -115.0), 1.35, true],
		[Vector2(-520.0, -260.0), 1.40, false],
		[Vector2( 530.0, -260.0), 1.40, true],
		[Vector2(-115.0, -410.0), 1.60, false],
		[Vector2( 115.0, -410.0), 1.50, true],
	]:
		_place_prop(props, TEX_EGGS, e[0], e[1], e[2], 1)

	# Sun-bleached desert beast fossil ribcages
	for r in [
		[Vector2(-620.0, 190.0), 1.5, false],
		[Vector2( 220.0, 190.0), 1.35, true],
		[Vector2( 740.0, -105.0), 1.45, false],
		[Vector2(-740.0, -260.0), 1.35, true],
	]:
		_place_prop(props, TEX_RIBCAGE, r[0], r[1], r[2], 1)

	# Classic RO wooden signpost welcoming adventurers at spawn!
	_place_prop(props, TEX_SIGNPOST, Vector2(-135.0, 190.0), 1.55, false, 1)

	# Decorative sandstone boulder mounds
	for rk in [
		[Vector2(-1140.0, 190.0), 1.7, false],
		[Vector2( 1130.0, 190.0), 1.7, true],
		[Vector2(  950.0,  48.0), 1.3, false],
		[Vector2(-1010.0, -105.0), 1.3, true],
		[Vector2(  350.0, -115.0), 1.25, false],
	]:
		_place_prop(props, TEX_ROCK, rk[0], rk[1], rk[2], 1)

	# Flickering Wooden Mine Torches illuminating ladders, ropes, and egg chambers!
	var torch_spots: Array = [
		Vector2(-810.0, 190.0), Vector2( -95.0, 190.0), Vector2( 125.0, 190.0), Vector2( 810.0, 190.0),
		Vector2(-460.0,  48.0), Vector2( 170.0,  42.0), Vector2( 460.0,  48.0),
		Vector2(-610.0, -105.0), Vector2( -95.0, -115.0), Vector2( 105.0, -115.0), Vector2( 620.0, -105.0),
		Vector2(-420.0, -260.0), Vector2( 420.0, -260.0),
		Vector2( -70.0, -410.0), Vector2(  70.0, -410.0),
	]
	for idx in range(torch_spots.size()):
		_place_torch(props, torch_spots[idx], float(idx) * 1.13)


func _place_prop(parent: Node2D, tex: Texture2D, floor_pos: Vector2, sc: float, flip_x: bool, z_ord: int) -> void:
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.flip_h = flip_x
	spr.scale = Vector2(sc, sc)
	spr.position = Vector2(floor_pos.x, floor_pos.y - float(tex.get_height()) * sc * 0.5 + 2.0)
	spr.z_index = z_ord
	parent.add_child(spr)


func _place_torch(parent: Node2D, floor_pos: Vector2, phase: float) -> void:
	var sc: float = 1.55
	var spr := Sprite2D.new()
	spr.texture = TEX_TORCH
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2(sc, sc)
	spr.position = Vector2(floor_pos.x, floor_pos.y - float(TEX_TORCH.get_height()) * sc * 0.5 + 2.0)
	spr.z_index = 1
	parent.add_child(spr)

	# Warm radial ambient glow halo pulsing gently around the flame
	var glow := Polygon2D.new()
	var pts := PackedVector2Array()
	var radius: float = 68.0
	for k in range(16):
		var ang: float = TAU * float(k) / 16.0
		pts.append(Vector2(cos(ang) * radius, sin(ang) * radius))
	glow.polygon = pts
	glow.position = Vector2(floor_pos.x, floor_pos.y - float(TEX_TORCH.get_height()) * sc + 14.0)
	glow.color = Color(1.0, 0.65, 0.2, 0.2)
	glow.z_index = 0
	parent.add_child(glow)
	_torch_glows.append(glow)
	_torch_phases.append(phase)


func _build_dust_particles(parent: Node2D) -> void:
	var dust := CPUParticles2D.new()
	dust.name = "DesertDustMotes"
	dust.position = Vector2(0.0, -160.0)
	dust.amount = 64
	dust.lifetime = 7.5
	dust.preprocess = 4.0
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(1150.0, 340.0)
	dust.direction = Vector2(0.4, 0.8)
	dust.spread = 35.0
	dust.gravity = Vector2(2.0, 4.0)
	dust.initial_velocity_min = 6.0
	dust.initial_velocity_max = 18.0
	dust.scale_amount_min = 2.0
	dust.scale_amount_max = 4.0
	dust.color = Color(1.0, 0.88, 0.56, 0.35)
	dust.z_index = 12
	parent.add_child(dust)


# --- MULTIPLAYER PLAYER & ANT SPAWNING ---

func _spawn_player(peer_id: int) -> void:
	if players_container.has_node(str(peer_id)):
		return

	var player := player_scene.instantiate()
	player.name = str(peer_id)
	players_container.add_child(player)
	player.global_position = Vector2(randf_range(-110.0, 110.0), 110.0)
	print("[SERVER] Spawned player for peer ", peer_id)


func _despawn_player(peer_id: int) -> void:
	if players_container.has_node(str(peer_id)):
		players_container.get_node(str(peer_id)).queue_free()
		print("[SERVER] Despawned player for peer ", peer_id)


func _get_random_surface_point() -> Vector2:
	var surfaces := get_tree().get_nodes_in_group("spawn_surfaces")
	if surfaces.is_empty():
		return Vector2(0.0, 110.0)

	var surface: Node2D = surfaces.pick_random()
	var col := surface.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if not col or not (col.shape is RectangleShape2D):
		return surface.global_position

	var size: Vector2 = col.shape.size * col.global_scale
	var half_w: float = maxf(0.0, (size.x * 0.5) - edge_margin)
	var random_x: float = col.global_position.x + randf_range(-half_w, half_w)
	var surface_top_y: float = col.global_position.y - (size.y * 0.5) - ant_half_height

	return Vector2(random_x, surface_top_y)


func _spawn_ant_random() -> void:
	_ant_counter += 1
	var ant := ant_scene.instantiate()
	ant.name = "Ant_%d" % _ant_counter
	ant.global_position = _get_random_surface_point()
	enemies_container.add_child(ant)

	ant.tree_exited.connect(_on_ant_died)


func _on_ant_died() -> void:
	if not is_inside_tree() or not multiplayer.is_server():
		return
	await get_tree().create_timer(4.0).timeout
	if is_inside_tree():
		_spawn_ant_random()
