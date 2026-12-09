extends Control

## Interactive MapleStory-style Continent World Map!
## Shows Sunshore Island, all 6 Victoria Island Towns, all 7 Main Fields, and Payon Ant Tunnel I,
## with live "You Are Here" bouncing pin, hover details, and click-to-highlight BFS navigation routes!

signal zone_info_changed(info_text: String, route_text: String)

var local_player: Node2D = null
var _pulse_time: float = 0.0
var _hovered_zone: String = ""
var _target_zone: String = ""
var _cached_current_zone: String = ""
var _route_path: Array[String] = []

# Normalized (0..1) visual layout of the continent so it scales crisply at any size!
const ZONES: Dictionary = {
	"SunshoreBeach": {
		"name": "Sunshore Island", "short": "Sunshore\nIsland", "region": "Tutorial Island",
		"kind": "town", "pos": Vector2(0.115, 0.78), "color": Color(0.98, 0.82, 0.36),
		"desc": "Starter Beach • Lumi, Pip, Garrick, Merchant Tilly, Kori, Capt. Brine • Snails, Clams, Oysters, Crabs",
	},
	"PortBreeze": {
		"name": "Port Breeze Harbor", "short": "Port Breeze", "region": "Victoria Island",
		"kind": "town", "pos": Vector2(0.285, 0.72), "color": Color(0.36, 0.78, 0.98),
		"desc": "Coastal Town • Merchant Coral (Dynamic Shop) & Harbor Guide Wren • Ferry to Sunshore Island",
	},
	"BreezeMeadow": {
		"name": "Breeze Meadow", "short": "Breeze\nMeadow", "region": "Victoria Island",
		"kind": "field", "pos": Vector2(0.415, 0.77), "color": Color(0.50, 0.86, 0.44),
		"desc": "Hunting Field • Beach Snails & Dew Slimes",
	},
	"Cloverton": {
		"name": "Cloverton Village", "short": "Cloverton", "region": "Victoria Island",
		"kind": "town", "pos": Vector2(0.560, 0.79), "color": Color(0.42, 0.90, 0.48),
		"desc": "Meadow Town • Merchant Daisy (Dynamic Shop) & Elder Rowan",
	},
	"CloverHuntingGround": {
		"name": "Clover Hunting Ground", "short": "Clover\nGrounds", "region": "Victoria Island",
		"kind": "field", "pos": Vector2(0.715, 0.75), "color": Color(0.58, 0.86, 0.36),
		"desc": "3-Tier Hunting Field • Dew Slimes & Cap Shrooms",
	},
	"SunkenWoods": {
		"name": "Sunken Woods", "short": "Sunken\nWoods", "region": "Victoria Island",
		"kind": "field", "pos": Vector2(0.815, 0.61), "color": Color(0.26, 0.74, 0.48),
		"desc": "Forest Field • Cap Shrooms & Moss Stumps • Path down to Deephollow",
	},
	"Elderwood": {
		"name": "Elderwood Canopy", "short": "Elderwood", "region": "Victoria Island",
		"kind": "town", "pos": Vector2(0.880, 0.42), "color": Color(0.22, 0.86, 0.62),
		"desc": "Treetop Town • Merchant Sylph (Dynamic Shop) & Sage Fern",
	},
	"CanopyTrail": {
		"name": "Canopy Trail", "short": "Canopy\nTrail", "region": "Victoria Island",
		"kind": "field", "pos": Vector2(0.780, 0.24), "color": Color(0.46, 0.76, 0.42),
		"desc": "Highland Forest Pass • Moss Stumps & Tusk Boars",
	},
	"Cinderholm": {
		"name": "Cinderholm Mesa", "short": "Cinderholm", "region": "Victoria Island",
		"kind": "town", "pos": Vector2(0.620, 0.16), "color": Color(0.94, 0.48, 0.32),
		"desc": "Highland Town • Merchant Flint (Dynamic Shop) & Chief Crag",
	},
	"RedrockCanyon": {
		"name": "Redrock Canyon", "short": "Redrock\nCanyon", "region": "Victoria Island",
		"kind": "field", "pos": Vector2(0.490, 0.28), "color": Color(0.86, 0.44, 0.28),
		"desc": "Canyon Hunting Field • Moss Stumps & Tusk Boars",
	},
	"Shadowport": {
		"name": "Shadowport Skyline", "short": "Shadowport", "region": "Victoria Island",
		"kind": "town", "pos": Vector2(0.320, 0.29), "color": Color(0.56, 0.56, 0.96),
		"desc": "Twilight City • Merchant Jinx (Dynamic Shop) & Scout Shade",
	},
	"DuskOutskirts": {
		"name": "Dusk Outskirts", "short": "Dusk\nOutskirts", "region": "Victoria Island",
		"kind": "field", "pos": Vector2(0.280, 0.50), "color": Color(0.48, 0.50, 0.84),
		"desc": "Twilight Marsh Field • Dew Slimes & Ink Octos",
	},
	"CrossroadBasin": {
		"name": "Crossroad Basin", "short": "Crossroad\nBasin", "region": "Victoria Island",
		"kind": "field", "pos": Vector2(0.495, 0.50), "color": Color(0.80, 0.84, 0.48),
		"desc": "Central 4-Way Hub Field • Cap Shrooms, Tusk Boars & Ink Octos",
	},
	"Deephollow": {
		"name": "Deephollow Sanctuary", "short": "Deephollow", "region": "Victoria Island",
		"kind": "town", "pos": Vector2(0.660, 0.49), "color": Color(0.58, 0.68, 0.98),
		"desc": "Subterranean Town • Merchant Moss (Dynamic Shop) & Keeper Umbra • Gateway to Ant Tunnel",
	},
	"PayonAntTunnel": {
		"name": "Payon Ant Tunnel I", "short": "Ant Tunnel I", "region": "Deephollow Dungeon",
		"kind": "dungeon", "pos": Vector2(0.755, 0.41), "color": Color(0.76, 0.50, 0.90),
		"desc": "Cavern Dungeon • Soldier Ants & Hatching Ant Eggs • East Shrine warps to Port Breeze",
	},
}

# Bidirectional portal edges (+ sea ferry flag)
const EDGES: Array = [
	["SunshoreBeach", "PortBreeze", true],
	["PortBreeze", "BreezeMeadow", false],
	["PortBreeze", "DuskOutskirts", false],
	["BreezeMeadow", "Cloverton", false],
	["Cloverton", "CloverHuntingGround", false],
	["Cloverton", "CrossroadBasin", false],
	["CloverHuntingGround", "SunkenWoods", false],
	["SunkenWoods", "Elderwood", false],
	["SunkenWoods", "Deephollow", false],
	["Elderwood", "CanopyTrail", false],
	["CanopyTrail", "Cinderholm", false],
	["Cinderholm", "RedrockCanyon", false],
	["RedrockCanyon", "CrossroadBasin", false],
	["Shadowport", "DuskOutskirts", false],
	["Shadowport", "CrossroadBasin", false],
	["CrossroadBasin", "Deephollow", false],
	["Deephollow", "PayonAntTunnel", false],
]


func setup(p_local_player: Node2D) -> void:
	local_player = p_local_player
	mouse_filter = Control.MOUSE_FILTER_STOP
	_recompute_route()
	_emit_info()


func clear_route() -> void:
	_target_zone = ""
	_route_path.clear()
	_emit_info()
	queue_redraw()


func _get_current_zone() -> String:
	if local_player != null and is_instance_valid(local_player):
		var zn = local_player.get("current_zone_name")
		if zn != null and str(zn) != "" and ZONES.has(str(zn)):
			return str(zn)
	return "SunshoreBeach"


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_pulse_time += delta
	var cur: String = _get_current_zone()
	if cur != _cached_current_zone:
		_cached_current_zone = cur
		if _target_zone == cur:
			_target_zone = ""
		_recompute_route()
		_emit_info()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var found: String = _hit_test_zone(event.position)
		if found != _hovered_zone:
			_hovered_zone = found
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if found != "" else Control.CURSOR_ARROW
			_emit_info()
			queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var clicked: String = _hit_test_zone(event.position)
		if clicked != "":
			var cur: String = _get_current_zone()
			if clicked == cur or clicked == _target_zone:
				_target_zone = ""
			else:
				_target_zone = clicked
			_recompute_route()
			_emit_info()
			queue_redraw()
			accept_event()


func _node_screen_pos(zname: String) -> Vector2:
	var npos: Vector2 = ZONES[zname]["pos"]
	var pad := Vector2(22.0, 20.0)
	var usable: Vector2 = size - pad * 2.0
	return Vector2(pad.x + npos.x * usable.x, pad.y + npos.y * usable.y)


func _hit_test_zone(pt: Vector2) -> String:
	var best: String = ""
	var best_d: float = 24.0
	for zname in ZONES.keys():
		var d: float = pt.distance_to(_node_screen_pos(zname))
		if d < best_d:
			best_d = d
			best = zname
	return best


func _get_neighbors(zname: String) -> Array[String]:
	var out: Array[String] = []
	for e in EDGES:
		if e[0] == zname:
			out.append(e[1])
		elif e[1] == zname:
			out.append(e[0])
	return out


func _recompute_route() -> void:
	_route_path.clear()
	var start: String = _get_current_zone()
	if _target_zone == "" or _target_zone == start or not ZONES.has(_target_zone):
		return
	var queue: Array = [[start]]
	var seen: Dictionary = {start: true}
	while not queue.is_empty():
		var path: Array = queue.pop_front()
		var last: String = str(path[path.size() - 1])
		if last == _target_zone:
			for step in path:
				_route_path.append(str(step))
			return
		for nxt in _get_neighbors(last):
			if not seen.has(nxt):
				seen[nxt] = true
				var np := path.duplicate()
				np.append(nxt)
				queue.append(np)


func _emit_info() -> void:
	var cur: String = _get_current_zone()
	var inspect: String = _hovered_zone if _hovered_zone != "" else (_target_zone if _target_zone != "" else cur)
	var zd: Dictionary = ZONES.get(inspect, ZONES["SunshoreBeach"])
	var neigh_names: Array[String] = []
	for nb in _get_neighbors(inspect):
		neigh_names.append(str(ZONES[nb]["name"]))
	var tag: String = "  [YOU ARE HERE]" if inspect == cur else ("  [DESTINATION]" if inspect == _target_zone else "")
	var info_txt: String = "%s (%s)%s\n%s\nPortals -> %s" % [
		str(zd["name"]),
		str(zd["region"]),
		tag,
		str(zd["desc"]),
		", ".join(neigh_names),
	]
	var route_txt: String = ""
	if _route_path.size() >= 2:
		var steps: Array[String] = []
		for s in _route_path:
			steps.append(str(ZONES[s]["name"]))
		route_txt = "Route (%d portals): %s" % [_route_path.size() - 1, "  ->  ".join(steps)]
	else:
		route_txt = "Tip: Click any map node to highlight the shortest portal route from %s!" % str(ZONES[cur]["name"])
	zone_info_changed.emit(info_txt, route_txt)


func _is_route_edge(a: String, b: String) -> bool:
	if _route_path.size() < 2:
		return false
	for i in range(_route_path.size() - 1):
		var u: String = _route_path[i]
		var v: String = _route_path[i + 1]
		if (u == a and v == b) or (u == b and v == a):
			return true
	return false


func _draw_ellipse_poly(center: Vector2, rx: float, ry: float, col: Color, border_col: Color = Color(0, 0, 0, 0), border_w: float = 0.0) -> void:
	var pts := PackedVector2Array()
	for k in range(36):
		var ang: float = TAU * float(k) / 36.0
		pts.append(center + Vector2(cos(ang) * rx, sin(ang) * ry))
	draw_colored_polygon(pts, col)
	if border_w > 0.0 and border_col.a > 0.0:
		pts.append(pts[0])
		draw_polyline(pts, border_col, border_w, true)


func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	var w: float = size.x
	var h: float = size.y
	if w < 10.0 or h < 10.0:
		return

	# 1. Ocean parchment-sea background + soft horizontal water shimmer bands
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.17, 0.28, 1.0), true)
	for band in range(0, int(h), 18):
		var alpha: float = 0.05 if ((band / 18) % 2 == 0) else 0.0
		if alpha > 0.0:
			draw_rect(Rect2(0.0, float(band), w, 10.0), Color(0.24, 0.56, 0.78, alpha), true)

	# 2. Illustrated Landmasses (Sunshore Island + Victoria Island with regional biome tints!)
	var vic_center := Vector2(w * 0.58, h * 0.49)
	_draw_ellipse_poly(vic_center + Vector2(0, 4), w * 0.37, h * 0.42, Color(0.14, 0.38, 0.50, 0.55)) # coastal surf halo
	_draw_ellipse_poly(vic_center, w * 0.35, h * 0.39, Color(0.19, 0.38, 0.25, 0.96), Color(0.48, 0.70, 0.46, 0.95), 2.5)
	# Subtle biome ground patches on Victoria Island
	_draw_ellipse_poly(Vector2(w * 0.58, h * 0.20), w * 0.14, h * 0.10, Color(0.52, 0.28, 0.20, 0.52)) # Northern Cinderholm highlands
	_draw_ellipse_poly(Vector2(w * 0.82, h * 0.46), w * 0.10, h * 0.16, Color(0.12, 0.44, 0.32, 0.55)) # Eastern Elderwood canopy
	_draw_ellipse_poly(Vector2(w * 0.31, h * 0.38), w * 0.09, h * 0.16, Color(0.20, 0.22, 0.44, 0.55)) # Western Shadowport twilight
	_draw_ellipse_poly(Vector2(w * 0.67, h * 0.48), w * 0.11, h * 0.09, Color(0.18, 0.24, 0.42, 0.58)) # Central Deephollow hollow

	var sun_center := _node_screen_pos("SunshoreBeach")
	_draw_ellipse_poly(sun_center + Vector2(0, 3), w * 0.095, h * 0.135, Color(0.18, 0.48, 0.58, 0.55))
	_draw_ellipse_poly(sun_center, w * 0.082, h * 0.115, Color(0.76, 0.64, 0.36, 0.96), Color(0.98, 0.88, 0.56, 0.96), 2.2)

	# Continent Watermark Headers
	draw_string(font, Vector2(w * 0.44, 22.0), "VICTORIA ISLAND", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.92, 0.96, 0.84, 0.85))
	draw_string(font, Vector2(sun_center.x - 42.0, sun_center.y + h * 0.14), "TUTORIAL ISLAND", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.98, 0.88, 0.58, 0.85))

	# 3. Connecting Portal Routes (highlight active BFS route in animated gold!)
	var pulse: float = 0.5 + 0.5 * sin(_pulse_time * 5.0)
	for e in EDGES:
		var a: String = e[0]
		var b: String = e[1]
		var is_ferry: bool = bool(e[2])
		var pa: Vector2 = _node_screen_pos(a)
		var pb: Vector2 = _node_screen_pos(b)
		var on_route: bool = _is_route_edge(a, b)

		if on_route:
			draw_line(pa, pb, Color(1.0, 0.86, 0.28, 0.32 + pulse * 0.22), 8.0, true)
			draw_line(pa, pb, Color(1.0, 0.96, 0.58, 0.98), 3.4, true)
		elif is_ferry:
			draw_dashed_line(pa, pb, Color(0.74, 0.92, 1.0, 0.82), 2.4, 6.0)
		else:
			draw_line(pa, pb, Color(0.08, 0.14, 0.18, 0.72), 4.2, true)
			draw_line(pa, pb, Color(0.86, 0.82, 0.64, 0.78), 2.0, true)

	# Directional golden dots flowing along active route!
	if _route_path.size() >= 2:
		var t_flow: float = fmod(_pulse_time * 0.9, 1.0)
		for i in range(_route_path.size() - 1):
			var pa: Vector2 = _node_screen_pos(_route_path[i])
			var pb: Vector2 = _node_screen_pos(_route_path[i + 1])
			var dot_p: Vector2 = pa.lerp(pb, t_flow)
			draw_circle(dot_p, 4.2, Color(1.0, 1.0, 0.90, 0.98))

	# 4. Draw Map Nodes (Towns = large ringed emblem, Fields = medium dot, Dungeon = violet diamond-ring)
	var cur_zone: String = _get_current_zone()
	for zname in ZONES.keys():
		var zd: Dictionary = ZONES[zname]
		var pt: Vector2 = _node_screen_pos(zname)
		var kind: String = str(zd["kind"])
		var col: Color = zd["color"]
		var is_cur: bool = (zname == cur_zone)
		var is_hov: bool = (zname == _hovered_zone)
		var is_tgt: bool = (zname == _target_zone)
		var on_r: bool = _route_path.has(zname)

		var rad: float = 10.5 if kind == "town" else (8.5 if kind == "dungeon" else 7.2)
		if is_hov or is_tgt:
			draw_circle(pt, rad + 6.5 + pulse * 2.0, Color(1.0, 0.94, 0.54, 0.34))
		elif on_r:
			draw_circle(pt, rad + 4.5, Color(1.0, 0.86, 0.30, 0.28))

		# Dark crisp outline + colored node fill + glossy inner highlight
		draw_circle(pt, rad + 2.2, Color(0.05, 0.08, 0.12, 0.98))
		draw_circle(pt, rad, col)
		if kind == "town":
			draw_arc(pt, rad + 1.0, 0.0, TAU, 24, Color(1.0, 0.96, 0.78, 0.95), 1.8, true)
			draw_circle(pt, 3.6, Color(1.0, 0.99, 0.92, 0.96))
		elif kind == "dungeon":
			draw_arc(pt, rad + 1.0, 0.0, TAU, 20, Color(0.95, 0.72, 1.0, 0.95), 1.6, true)
			draw_circle(pt, 2.8, Color(0.24, 0.08, 0.36, 0.95))
		else:
			draw_circle(pt + Vector2(-2.0, -2.0), 2.1, Color(1.0, 1.0, 1.0, 0.55))

		# Crisp shadowed map label below node
		var lines: PackedStringArray = str(zd["short"]).split("\n")
		var fsize: int = 11 if kind == "town" else 10
		var lbl_col: Color = Color(1.0, 0.96, 0.74) if (kind == "town" or is_cur or is_hov) else Color(0.84, 0.92, 0.98)
		for li in range(lines.size()):
			var line: String = lines[li]
			var tw: float = font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
			var tx: float = pt.x - tw * 0.5
			var ty: float = pt.y + rad + 12.0 + float(li) * 11.0
			draw_string(font, Vector2(tx + 1.0, ty + 1.0), line, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0.03, 0.05, 0.09, 0.95))
			draw_string(font, Vector2(tx, ty), line, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, lbl_col)

	# 5. Bouncing "YOU ARE HERE" MapleStory-style Character Pin on current zone!
	if ZONES.has(cur_zone):
		var cp: Vector2 = _node_screen_pos(cur_zone)
		var bob: float = absf(sin(_pulse_time * 4.5)) * 6.0
		var pin_tip := cp + Vector2(0.0, -13.0 - bob)
		# Expanding radar ring on current node
		var ring_r: float = 12.0 + fmod(_pulse_time * 18.0, 18.0)
		var ring_a: float = clampf(1.0 - (ring_r - 12.0) / 18.0, 0.0, 1.0) * 0.75
		draw_arc(cp, ring_r, 0.0, TAU, 28, Color(1.0, 0.92, 0.24, ring_a), 2.0, true)
		# Golden pin body + glowing shadow-spirit head icon inside!
		var tri := PackedVector2Array([
			pin_tip,
			pin_tip + Vector2(-7.0, -12.0),
			pin_tip + Vector2( 7.0, -12.0),
		])
		draw_colored_polygon(tri, Color(1.0, 0.86, 0.16, 1.0))
		var head_c := pin_tip + Vector2(0.0, -16.0)
		draw_circle(head_c, 9.5, Color(0.10, 0.08, 0.16, 1.0))
		draw_circle(head_c, 7.8, Color(1.0, 0.90, 0.22, 1.0))
		draw_circle(head_c, 5.8, Color(0.18, 0.15, 0.30, 1.0))
		# Cute glowing golden eyes on the pin!
		draw_circle(head_c + Vector2(-2.0, -0.5), 1.4, Color(1.0, 0.92, 0.35, 1.0))
		draw_circle(head_c + Vector2( 2.0, -0.5), 1.4, Color(1.0, 0.92, 0.35, 1.0))

	# 6. Compact Legend (top-left)
	var lx: float = 12.0
	var ly: float = 16.0
	draw_circle(Vector2(lx + 5, ly), 5.5, Color(0.42, 0.90, 0.48))
	draw_arc(Vector2(lx + 5, ly), 6.0, 0, TAU, 16, Color(1.0, 0.96, 0.78), 1.5)
	draw_string(font, Vector2(lx + 15, ly + 4), "Town (Shop & Guide)", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.92, 0.94, 0.98))
	draw_circle(Vector2(lx + 5, ly + 16), 4.5, Color(0.58, 0.86, 0.36))
	draw_string(font, Vector2(lx + 15, ly + 20), "Hunting Field", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.84, 0.90, 0.96))
	draw_circle(Vector2(lx + 5, ly + 32), 4.5, Color(0.76, 0.50, 0.90))
	draw_string(font, Vector2(lx + 15, ly + 36), "Dungeon", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.88, 0.80, 0.98))

	# Crisp frame border
	draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2(1.0, 1.0)), Color(0.42, 0.52, 0.68, 0.9), false, 1.5)
