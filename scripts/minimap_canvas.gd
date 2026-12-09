extends Control

## Live MapleStory Classic-style Mini-Map renderer!
## Automatically tracks the local player's active zone (Sunshore Beach or Payon Ant Tunnel I)
## and draws platforms, slopes, hanging ropes/ladders, NPCs (green), portals (cyan),
## other players in the same zone (red), and your character (yellow).

var world_map: Node2D = null
var local_player: Node2D = null

var _active_zone_name: String = ""
var _is_beach_zone: bool = false
var _bounds: Rect2 = Rect2(Vector2(-1220, -540), Vector2(2440, 820))
var _platforms: Array = []   # { "kind": "flat"|"ground"|"slope", "p0": Vector2, "p1": Vector2 }
var _climbables: Array = []  # { "x": float, "y0": float, "y1": float, "is_rope": bool }
var _portals: Array = []     # { "pos": Vector2, "is_exit": bool }
var _npcs: Array = []        # { "pos": Vector2 }
var _pulse_time: float = 0.0
var _layout_signature: int = -1


func setup(p_world_map: Node2D, p_local_player: Node2D) -> void:
	world_map = p_world_map
	local_player = p_local_player
	refresh_map_geometry()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_pulse_time += delta
	if world_map != null and is_instance_valid(world_map):
		var zname: String = _get_current_zone_name()
		var sig: int = _compute_layout_signature(zname)
		if zname != _active_zone_name or sig != _layout_signature:
			refresh_map_geometry()
	queue_redraw()


func _get_current_zone_name() -> String:
	if local_player != null and is_instance_valid(local_player):
		var zn = local_player.get("current_zone_name")
		if zn != null and str(zn) != "":
			return str(zn)
	return "SunshoreBeach"


func _get_zone_root(zname: String) -> Node2D:
	if not world_map or not is_instance_valid(world_map):
		return null
	if world_map.has_method("get_zone_node"):
		var zn: Node2D = world_map.get_zone_node(zname)
		if zn != null:
			return zn
	return world_map


func _compute_layout_signature(zname: String) -> int:
	var root := _get_zone_root(zname)
	if not root:
		return 0
	var p := root.get_node_or_null("MapLayout/Platforms")
	var c := root.get_node_or_null("MapLayout/Climbables")
	var r := root.get_node_or_null("MapLayout/Props")
	var n := root.get_node_or_null("MapLayout/NPCs")
	var pt := root.get_node_or_null("MapLayout/Portals")
	return (
		(p.get_child_count() if p else 0) * 100000
		+ (c.get_child_count() if c else 0) * 1000
		+ (r.get_child_count() if r else 0) * 100
		+ (n.get_child_count() if n else 0) * 10
		+ (pt.get_child_count() if pt else 0)
	)


func refresh_map_geometry() -> void:
	_platforms.clear()
	_climbables.clear()
	_portals.clear()
	_npcs.clear()

	if not world_map or not is_instance_valid(world_map):
		return

	_active_zone_name = _get_current_zone_name()
	if world_map.has_method("is_outdoor_zone"):
		_is_beach_zone = bool(world_map.is_outdoor_zone(_active_zone_name))
	else:
		_is_beach_zone = _active_zone_name.to_lower().contains("beach")
	_layout_signature = _compute_layout_signature(_active_zone_name)

	if world_map.has_method("get_zone_bounds"):
		_bounds = world_map.get_zone_bounds(_active_zone_name)
	elif world_map.has_method("get_map_bounds"):
		_bounds = world_map.get_map_bounds()

	var root := _get_zone_root(_active_zone_name)
	if not root:
		return

	# 1. Scan all Platforms & Slopes (supports both Payon 0..4 and Beach 5..9 styles!)
	var plats_node := root.get_node_or_null("MapLayout/Platforms")
	if plats_node:
		for child in plats_node.get_children():
			if not (child is Node2D):
				continue
			var st_val = child.get("style")
			var style_i: int = int(st_val) if st_val != null else 0
			var base_st: int = style_i - 5 if style_i >= 5 else style_i
			var sc_val = child.get("visual_scale")
			var sc: float = float(sc_val) if sc_val != null else 1.5
			var pos: Vector2 = child.global_position

			if base_st == 3 or base_st == 4:
				var hw: float = 48.0 * sc
				var rise: float = 24.0 * sc
				var p0: Vector2 = Vector2(pos.x - hw, pos.y + rise) if base_st == 3 else Vector2(pos.x - hw, pos.y)
				var p1: Vector2 = Vector2(pos.x + hw, pos.y) if base_st == 3 else Vector2(pos.x + hw, pos.y + rise)
				_platforms.append({"kind": "slope", "p0": p0, "p1": p1})
			else:
				var pw_val = child.get("platform_width")
				var pw: float = float(pw_val) if pw_val != null else 280.0
				var hw: float = pw * 0.5
				_platforms.append({
					"kind": "ground" if base_st == 2 else "flat",
					"p0": Vector2(pos.x - hw, pos.y),
					"p1": Vector2(pos.x + hw, pos.y),
				})

	# 2. Scan all Hanging Ropes & Ladders
	var climbs_node := root.get_node_or_null("MapLayout/Climbables")
	if climbs_node:
		for child in climbs_node.get_children():
			if not (child is Node2D):
				continue
			var is_r: bool = bool(child.get("is_rope"))
			var ch_val = child.get("climb_height")
			var ch: float = float(ch_val) if ch_val != null else 120.0
			var pos: Vector2 = child.global_position
			_climbables.append({
				"x": pos.x,
				"y0": pos.y,
				"y1": pos.y + ch,
				"is_rope": is_r,
			})

	# 3. Scan interactive Portals under MapLayout/Portals
	var portals_node := root.get_node_or_null("MapLayout/Portals")
	if portals_node:
		for child in portals_node.get_children():
			if child is Node2D:
				var is_ex: bool = true
				if child.get("is_exit_portal") != null:
					is_ex = bool(child.get("is_exit_portal"))
				_portals.append({"pos": child.global_position, "is_exit": is_ex})

	# Also include decorative Exit Portal props if no MapPortal overlaps near them
	var props_node := root.get_node_or_null("MapLayout/Props")
	if props_node:
		for child in props_node.get_children():
			if not (child is Node2D):
				continue
			var pk_val = child.get("prop_kind")
			if pk_val == null:
				continue
			var pk: int = int(pk_val)
			if pk == 1 or pk == 13:
				var already: bool = false
				for ep in _portals:
					if ep["pos"].distance_to(child.global_position) < 90.0:
						already = true
						break
				if not already:
					_portals.append({"pos": child.global_position, "is_exit": true})

	# 4. Scan Tutorial NPCs under MapLayout/NPCs (MapleStory green dots!)
	var npcs_node := root.get_node_or_null("MapLayout/NPCs")
	if npcs_node:
		for child in npcs_node.get_children():
			if child is Node2D:
				_npcs.append({"pos": child.global_position})


func _world_to_mini(world_pos: Vector2) -> Vector2:
	var pad := Vector2(10.0, 10.0)
	var usable: Vector2 = size - pad * 2.0
	if usable.x <= 1.0 or usable.y <= 1.0:
		return Vector2.ZERO
	var nx: float = clampf((world_pos.x - _bounds.position.x) / maxf(1.0, _bounds.size.x), 0.0, 1.0)
	var ny: float = clampf((world_pos.y - _bounds.position.y) / maxf(1.0, _bounds.size.y), 0.0, 1.0)
	return Vector2(pad.x + nx * usable.x, pad.y + ny * usable.y)


func _draw() -> void:
	# 1. Classic MapleStory dark translucent minimap canvas & inner border
	var bg_col: Color = Color(0.06, 0.14, 0.22, 0.92) if _is_beach_zone else Color(0.055, 0.075, 0.115, 0.92)
	var ground_fill: Color = Color(0.32, 0.26, 0.16, 0.88) if _is_beach_zone else Color(0.16, 0.21, 0.29, 0.85)
	var ground_top: Color = Color(0.92, 0.82, 0.50, 0.96) if _is_beach_zone else Color(0.58, 0.72, 0.66, 0.95)
	var flat_top: Color = Color(0.84, 0.66, 0.44, 0.96) if _is_beach_zone else Color(0.54, 0.64, 0.76, 0.95)

	draw_rect(Rect2(Vector2.ZERO, size), bg_col, true)
	draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2(1.0, 1.0)), Color(0.28, 0.35, 0.48, 0.9), false, 1.0)

	# 2. Draw all Platforms & Slopes
	for p in _platforms:
		var a: Vector2 = _world_to_mini(p["p0"])
		var b: Vector2 = _world_to_mini(p["p1"])
		if p["kind"] == "ground":
			draw_rect(
				Rect2(Vector2(a.x, a.y), Vector2(maxf(2.0, b.x - a.x), maxf(3.0, size.y - a.y - 3.0))),
				ground_fill,
				true
			)
			draw_line(a, b, ground_top, 2.5)
		elif p["kind"] == "slope":
			var bottom_y: float = size.y - 3.0
			draw_colored_polygon(
				PackedVector2Array([a, b, Vector2(b.x, bottom_y), Vector2(a.x, bottom_y)]),
				ground_fill
			)
			draw_line(a, b, ground_top, 2.2)
		else:
			draw_line(a + Vector2(0, 1.5), b + Vector2(0, 1.5), Color(0.12, 0.16, 0.22, 0.95), 2.5)
			draw_line(a, b, flat_top, 2.0)

	# 3. Draw all Hanging Ropes & Wooden Ladders
	for c in _climbables:
		var top_pt: Vector2 = _world_to_mini(Vector2(c["x"], c["y0"]))
		var bot_pt: Vector2 = _world_to_mini(Vector2(c["x"], c["y1"]))
		if c["is_rope"]:
			draw_line(top_pt, bot_pt, Color(0.86, 0.72, 0.46, 0.92), 1.5)
		else:
			draw_line(top_pt + Vector2(-1.2, 0), bot_pt + Vector2(-1.2, 0), Color(0.76, 0.54, 0.34, 0.92), 1.2)
			draw_line(top_pt + Vector2( 1.2, 0), bot_pt + Vector2( 1.2, 0), Color(0.76, 0.54, 0.34, 0.92), 1.2)
			var ry: float = top_pt.y + 3.0
			while ry < bot_pt.y - 1.5:
				draw_line(Vector2(top_pt.x - 1.5, ry), Vector2(top_pt.x + 1.5, ry), Color(0.88, 0.68, 0.44, 0.85), 1.0)
				ry += 4.0

	# 4. Draw Portals (Radiant Golden & White MapleStory portal marker!)
	var pulse: float = 0.5 + 0.5 * sin(_pulse_time * 4.5)
	for pt in _portals:
		var mp: Vector2 = _world_to_mini(pt["pos"]) - Vector2(0.0, 4.5)
		if pt["is_exit"]:
			draw_circle(mp, 6.2 + pulse * 2.0, Color(1.0, 0.84, 0.30, 0.24 + pulse * 0.16))
			draw_circle(mp, 4.4, Color(0.18, 0.12, 0.03, 1.0))
			draw_circle(mp, 3.4, Color(1.0, 0.82, 0.26, 1.0))
			draw_circle(mp, 2.0, Color(1.0, 0.99, 0.94, 1.0))
		else:
			draw_circle(mp, 4.4 + pulse * 1.4, Color(1.0, 0.86, 0.36, 0.20 + pulse * 0.12))
			draw_circle(mp, 3.8, Color(0.18, 0.12, 0.03, 1.0))
			draw_circle(mp, 2.9, Color(1.0, 0.84, 0.34, 0.98))
			draw_circle(mp, 1.7, Color(1.0, 0.99, 0.94, 1.0))

	# 5. Draw NPCs (Classic MapleStory BRIGHT GREEN dots!)
	for n in _npcs:
		var np: Vector2 = _world_to_mini(n["pos"]) - Vector2(0.0, 3.0)
		draw_circle(np, 4.0, Color(0.05, 0.10, 0.06, 1.0))
		draw_circle(np, 3.0, Color(0.28, 0.94, 0.36, 1.0))
		draw_circle(np + Vector2(-0.7, -0.7), 1.0, Color(0.82, 1.0, 0.84, 0.95))

	# 6. Draw Other Players in the SAME zone (Classic MapleStory RED dots!)
	var players := get_tree().get_nodes_in_group("players")
	var padded_bounds := _bounds.grow(160.0)
	for p in players:
		if not (p is Node2D) or not is_instance_valid(p) or p == local_player:
			continue
		if not padded_bounds.has_point(p.global_position):
			continue
		var mp: Vector2 = _world_to_mini(p.global_position)
		draw_circle(mp, 4.2, Color(0.05, 0.05, 0.08, 1.0))
		draw_circle(mp, 3.1, Color(1.0, 0.24, 0.22, 1.0))
		draw_circle(mp + Vector2(-0.8, -0.8), 1.0, Color(1.0, 0.72, 0.68, 0.9))

	# 7. Draw Local Player on Top (Classic MapleStory BRIGHT YELLOW dot!)
	if local_player != null and is_instance_valid(local_player):
		var lp: Vector2 = _world_to_mini(local_player.global_position)
		draw_circle(lp, 4.8, Color(0.05, 0.05, 0.08, 1.0))
		draw_circle(lp, 3.6, Color(1.0, 0.92, 0.20, 1.0))
		draw_circle(lp + Vector2(-0.9, -0.9), 1.1, Color(1.0, 1.0, 0.86, 0.95))
