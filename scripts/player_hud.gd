extends CanvasLayer

const MINIMAP_CANVAS_SCRIPT = preload("res://scripts/minimap_canvas.gd")
const WORLD_MAP_CANVAS_SCRIPT = preload("res://scripts/world_map_canvas.gd")
const ICON_BLIT = preload("res://sprites/items/icon_blit.png")
const ICON_FIRST_AID = preload("res://sprites/items/icon_first_aid.png")
const ICON_MANA_CONVERT = preload("res://sprites/items/icon_mana_convert.png")
const TILLY_SHEET = preload("res://sprites/npcs/npc_tilly.png")

var _level_label: Label
var _weapon_hud_icon: TextureRect
var _weapon_hud_label: Label
var _hp_bar: ProgressBar
var _hp_text: Label
var _mp_bar: ProgressBar
var _mp_text: Label
var _exp_bar: ProgressBar
var _exp_text: Label
var _hud_first_aid_btn: Button
var _hud_mana_convert_btn: Button

var _map_btn: Button
var _worldmap_btn: Button
var _quest_btn: Button
var _stats_btn: Button
var _skills_btn: Button
var _equip_btn: Button
var _inv_btn: Button

# Independently moveable floating windows
var _minimap_window: PanelContainer
var _minimap_body: VBoxContainer
var _minimap_collapse_btn: Button
var _minimap_region_lbl: Label
var _minimap_name_lbl: Label
var _minimap_canvas: Control
var _minimap_mode: int = 0  # 0 = Full, 1 = Compact Header, 2 = Hidden

var _worldmap_window: PanelContainer
var _worldmap_canvas: Control
var _worldmap_info_lbl: Label
var _worldmap_route_lbl: Label

var _quest_window: PanelContainer
var _quest_list_box: VBoxContainer

var _skills_window: PanelContainer
var _skills_job_lbl: Label
var _skills_sp_lbl: Label
var _fa_lvl_lbl: Label
var _fa_desc_lbl: Label
var _fa_plus_btn: Button
var _fa_cast_btn: Button
var _mc_lvl_lbl: Label
var _mc_desc_lbl: Label
var _mc_plus_btn: Button
var _mc_cast_btn: Button

var _shop_window: PanelContainer
var _shop_vendor_lbl: Label
var _shop_reset_lbl: Label
var _shop_blits_lbl: Label
var _shop_left_tab_btns: Array[Button] = []
var _shop_left_tab: String = "shop"   # "shop" | "buyback" | "demand"
var _shop_left_list: VBoxContainer
var _shop_right_tab_btns: Array[Button] = []
var _shop_right_tab: int = 2          # 0 = Equip, 1 = Use, 2 = Etc (default Etc so loot is immediate!)
var _shop_right_list: VBoxContainer
var _active_vendor_id: String = "tilly"
var _shop_buy_qtys: Dictionary = {}   # item_id -> exact qty chosen in SpinBox
var _shop_sell_qtys: Dictionary = {}  # slot_idx -> exact qty chosen in SpinBox
var _shop_timer_accum: float = 0.0

var _inv_blits_lbl: Label

var _dialogue_window: PanelContainer
var _dlg_portrait: TextureRect
var _dlg_name_lbl: Label
var _dlg_title_lbl: Label
var _dlg_body_lbl: Label
var _dlg_page_lbl: Label
var _dlg_back_btn: Button
var _dlg_next_btn: Button
var _dlg_action_btn: Button
var _dlg_guide_btn: Button
var _dlg_npc_id: String = ""
var _dlg_pages: Array[String] = []
var _dlg_page_idx: int = 0
var _dlg_mode: String = "guide"  # "guide" | "offer" | "progress" | "turnin"
var _dlg_quest_id: String = ""

var _stats_window: PanelContainer
var _equip_window: PanelContainer
var _inv_window: PanelContainer
var _keybind_window: PanelContainer
var _all_windows: Array[PanelContainer] = []

# Drag state
var _drag_window: PanelContainer = null
var _drag_offset: Vector2 = Vector2.ZERO

# Keybind window widgets
var _action_buttons: Dictionary = {}
var _listening_action: String = ""

# Stats window widgets
var _ap_badge_lbl: Label
var _stat_val_labels: Dictionary = {}
var _stat_plus_buttons: Dictionary = {}
var _stat_summary_hp_lbl: Label
var _stat_summary_atk_lbl: Label
var _stat_summary_def_lbl: Label
var _stat_summary_misc_lbl: Label

# Equipment window widgets
var _equip_weapon_icon: TextureRect
var _equip_weapon_name: Label
var _equip_weapon_sub: Label
var _unequip_btn: Button

var _equip_shield_icon: TextureRect
var _equip_shield_name: Label
var _equip_shield_sub: Label
var _unequip_shield_btn: Button
var _armor_slot_ui: Dictionary = {}  # slot_key -> {"icon": TextureRect, "name": Label, "btn": Button}

var _stats_dmg_lbl: Label
var _stats_spd_lbl: Label
var _stats_box_lbl: Label
var _stats_def_lbl: Label

# Inventory window widgets (MapleStory Equip / Use / Etc tabs + Floor Drop!)
var _inv_tab_buttons: Array[Button] = []
var _inv_active_tab: int = 0  # 0 = Equip, 1 = Use, 2 = Etc
var _inv_slot_buttons: Array[Button] = []
var _inv_slot_icons: Array[TextureRect] = []
var _inv_slot_labels: Array[Label] = []
var _inv_slot_counts: Array[Label] = []
var _selected_inv_slot: int = -1
var _detail_name_lbl: Label
var _detail_desc_lbl: Label
var _detail_stats_lbl: Label
var _inv_equip_btn: Button
var _inv_drop_spin: SpinBox
var _inv_drop_btn: Button


func _ready() -> void:
	var player := get_parent()
	if not player or not player.is_multiplayer_authority():
		queue_free()
		return

	_build_hud()
	_build_minimap_window()
	_build_worldmap_window()
	_build_quest_window()
	_build_dialogue_window()
	_build_skills_window()
	_build_shop_window()
	_build_stats_window()
	_build_equipment_window()
	_build_inventory_window()
	_build_keybind_window()

	player.stats_changed.connect(_on_stats_changed)
	player.weapon_changed.connect(_on_gear_changed)
	player.shield_changed.connect(_on_gear_changed)
	if player.has_signal("armor_changed"):
		player.armor_changed.connect(func():
			_refresh_equipment_window()
			_refresh_stats_window()
		)
	player.inventory_changed.connect(_on_inventory_changed)
	if player.has_signal("quests_changed"):
		player.quests_changed.connect(_on_quests_changed)
	if player.has_signal("npc_dialogue_requested"):
		player.npc_dialogue_requested.connect(_open_npc_dialogue)
	if player.has_signal("shop_requested"):
		player.shop_requested.connect(_open_shop_window)
	if player.has_signal("buyback_changed"):
		player.buyback_changed.connect(_refresh_shop_window)
	if player.has_signal("zone_changed"):
		player.zone_changed.connect(_on_zone_changed)
	_refresh()
	_refresh_all_windows()
	_refresh_top_button_labels()


func _input(event: InputEvent) -> void:
	# Smooth window dragging (tracks mouse globally so fast drags never slip off the title bar)
	if _drag_window != null:
		if event is InputEventMouseMotion:
			var vp_size: Vector2 = get_viewport().get_visible_rect().size
			var target: Vector2 = event.position - _drag_offset
			var max_x: float = maxf(0.0, vp_size.x - _drag_window.size.x)
			var max_y: float = maxf(0.0, vp_size.y - 40.0)
			_drag_window.position = Vector2(
				clampf(target.x, 0.0, max_x),
				clampf(target.y, 0.0, max_y)
			)
			get_viewport().set_input_as_handled()
			return
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			_drag_window = null
			return

	if not (event is InputEventKey and event.pressed and not event.echo):
		return

	# Allow typing exact quantities into Shop SpinBoxes without triggering HUD window hotkeys!
	var focus_owner: Control = get_viewport().gui_get_focus_owner()
	if focus_owner is LineEdit and event.keycode != KEY_ESCAPE:
		return

	if _listening_action != "":
		get_viewport().set_input_as_handled()
		if event.keycode != KEY_ESCAPE:
			KeybindManager.set_keybind(_listening_action, event.keycode)
		_listening_action = ""
		_refresh_keybind_buttons()
		_refresh_top_button_labels()
		return

	if event.is_action_pressed("toggle_minimap"):
		_cycle_minimap_mode()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("toggle_worldmap"):
		_toggle_window(_worldmap_window)
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("toggle_quests"):
		_toggle_window(_quest_window)
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("toggle_stats"):
		_toggle_window(_stats_window)
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("toggle_skills"):
		_toggle_window(_skills_window)
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("toggle_equipment"):
		_toggle_window(_equip_window)
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("toggle_inventory"):
		_toggle_window(_inv_window)
		get_viewport().set_input_as_handled()
		return

	if event.keycode == KEY_ESCAPE:
		# Close the topmost visible character/keybind window, or open Key Settings if none are open
		var closed_any: bool = false
		for i in range(get_child_count() - 1, -1, -1):
			var child := get_child(i)
			if child is PanelContainer and _all_windows.has(child) and child.visible:
				child.visible = false
				if _drag_window == child:
					_drag_window = null
				closed_any = true
				break
		if not closed_any:
			_toggle_keybind_menu()
		get_viewport().set_input_as_handled()


func _build_hud() -> void:
	var top_btns := HBoxContainer.new()
	top_btns.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_btns.offset_left = -840.0
	top_btns.offset_top = 12.0
	top_btns.offset_right = -12.0
	top_btns.offset_bottom = 42.0
	top_btns.alignment = BoxContainer.ALIGNMENT_END
	top_btns.add_theme_constant_override("separation", 6)
	add_child(top_btns)

	_map_btn = Button.new()
	_map_btn.text = "Map (M)"
	_map_btn.focus_mode = Control.FOCUS_NONE
	_map_btn.pressed.connect(_cycle_minimap_mode)
	top_btns.add_child(_map_btn)

	_worldmap_btn = Button.new()
	_worldmap_btn.text = "World (W)"
	_worldmap_btn.focus_mode = Control.FOCUS_NONE
	_worldmap_btn.pressed.connect(func(): _toggle_window(_worldmap_window))
	top_btns.add_child(_worldmap_btn)

	_quest_btn = Button.new()
	_quest_btn.text = "Quests (Q)"
	_quest_btn.focus_mode = Control.FOCUS_NONE
	_quest_btn.pressed.connect(func(): _toggle_window(_quest_window))
	top_btns.add_child(_quest_btn)

	_stats_btn = Button.new()
	_stats_btn.text = "Stats (S)"
	_stats_btn.focus_mode = Control.FOCUS_NONE
	_stats_btn.pressed.connect(func(): _toggle_window(_stats_window))
	top_btns.add_child(_stats_btn)

	_skills_btn = Button.new()
	_skills_btn.text = "Skills (K)"
	_skills_btn.focus_mode = Control.FOCUS_NONE
	_skills_btn.pressed.connect(func(): _toggle_window(_skills_window))
	top_btns.add_child(_skills_btn)

	_equip_btn = Button.new()
	_equip_btn.text = "Equip (E)"
	_equip_btn.focus_mode = Control.FOCUS_NONE
	_equip_btn.pressed.connect(func(): _toggle_window(_equip_window))
	top_btns.add_child(_equip_btn)

	_inv_btn = Button.new()
	_inv_btn.text = "Inv (I)"
	_inv_btn.focus_mode = Control.FOCUS_NONE
	_inv_btn.pressed.connect(func(): _toggle_window(_inv_window))
	top_btns.add_child(_inv_btn)

	var keys_btn := Button.new()
	keys_btn.text = "Settings (Esc)"
	keys_btn.focus_mode = Control.FOCUS_NONE
	keys_btn.pressed.connect(_toggle_keybind_menu)
	top_btns.add_child(keys_btn)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_top = -72.0
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 14)
	vbox.add_child(top_row)

	_level_label = Label.new()
	_level_label.custom_minimum_size = Vector2(120, 0)
	_level_label.add_theme_font_size_override("font_size", 16)
	top_row.add_child(_level_label)

	var wep_box := HBoxContainer.new()
	wep_box.add_theme_constant_override("separation", 6)
	top_row.add_child(wep_box)

	_weapon_hud_icon = TextureRect.new()
	_weapon_hud_icon.custom_minimum_size = Vector2(22, 22)
	_weapon_hud_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_weapon_hud_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_weapon_hud_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wep_box.add_child(_weapon_hud_icon)

	_weapon_hud_label = Label.new()
	_weapon_hud_label.custom_minimum_size = Vector2(142, 0)
	_weapon_hud_label.add_theme_font_size_override("font_size", 13)
	_weapon_hud_label.add_theme_color_override("font_color", Color(0.92, 0.94, 1.0))
	wep_box.add_child(_weapon_hud_label)

	_hp_bar = _make_bar(Color(0.82, 0.18, 0.2), 22)
	_hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(_hp_bar)

	_hp_text = _make_bar_label()
	_hp_bar.add_child(_hp_text)

	_mp_bar = _make_bar(Color(0.18, 0.48, 0.88), 22)
	_mp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(_mp_bar)

	_mp_text = _make_bar_label()
	_mp_bar.add_child(_mp_text)

	_hud_first_aid_btn = Button.new()
	_hud_first_aid_btn.text = "[1] First Aide"
	_hud_first_aid_btn.icon = ICON_FIRST_AID
	_hud_first_aid_btn.expand_icon = false
	_hud_first_aid_btn.focus_mode = Control.FOCUS_NONE
	_hud_first_aid_btn.pressed.connect(func():
		var p := get_parent()
		if p and p.has_method("cast_first_aid"):
			p.cast_first_aid()
	)
	top_row.add_child(_hud_first_aid_btn)

	_hud_mana_convert_btn = Button.new()
	_hud_mana_convert_btn.text = "[2] MP Aide"
	_hud_mana_convert_btn.icon = ICON_MANA_CONVERT
	_hud_mana_convert_btn.expand_icon = false
	_hud_mana_convert_btn.focus_mode = Control.FOCUS_NONE
	_hud_mana_convert_btn.pressed.connect(func():
		var p := get_parent()
		if p and p.has_method("cast_mana_convert"):
			p.cast_mana_convert()
	)
	top_row.add_child(_hud_mana_convert_btn)

	_exp_bar = _make_bar(Color(0.85, 0.72, 0.15), 16)
	vbox.add_child(_exp_bar)

	_exp_text = _make_bar_label()
	_exp_bar.add_child(_exp_text)


# --- DRAGGABLE WINDOW FACTORY ---

func _create_draggable_window(title_text: String, win_size: Vector2, initial_pos: Vector2) -> Dictionary:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.custom_minimum_size = win_size
	panel.size = win_size
	panel.position = initial_pos
	panel.visible = false

	var frame_sb := StyleBoxFlat.new()
	frame_sb.bg_color = Color(0.10, 0.14, 0.22, 0.95)
	frame_sb.border_color = Color(0.52, 0.78, 0.96, 1.0)
	frame_sb.set_border_width_all(2)
	frame_sb.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", frame_sb)

	panel.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			panel.move_to_front()
	)
	add_child(panel)
	_all_windows.append(panel)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 0)
	panel.add_child(root_vbox)

	# Draggable title bar
	var title_bar := PanelContainer.new()
	title_bar.mouse_default_cursor_shape = Control.CURSOR_MOVE
	var bar_sb := StyleBoxFlat.new()
	bar_sb.bg_color = Color(0.16, 0.19, 0.26, 1.0)
	bar_sb.border_color = Color(0.28, 0.33, 0.44, 1.0)
	bar_sb.border_width_bottom = 1
	bar_sb.corner_radius_top_left = 4
	bar_sb.corner_radius_top_right = 4
	bar_sb.content_margin_left = 12
	bar_sb.content_margin_right = 8
	bar_sb.content_margin_top = 6
	bar_sb.content_margin_bottom = 6
	title_bar.add_theme_stylebox_override("panel", bar_sb)
	title_bar.gui_input.connect(_on_window_title_gui_input.bind(panel))
	root_vbox.add_child(title_bar)

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_PASS
	title_bar.add_child(header)

	var title := Label.new()
	title.text = title_text
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color(0.96, 0.94, 0.85))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(title)

	var hint := Label.new()
	hint.text = "drag  "
	hint.add_theme_font_size_override("font_size", 10)
	hint.add_theme_color_override("font_color", Color(0.56, 0.62, 0.74))
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(hint)

	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(26, 22)
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(func():
		panel.visible = false
		if _drag_window == panel:
			_drag_window = null
	)
	header.add_child(close_btn)

	var content_margin := MarginContainer.new()
	content_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_margin.add_theme_constant_override("margin_left", 12)
	content_margin.add_theme_constant_override("margin_right", 12)
	content_margin.add_theme_constant_override("margin_top", 10)
	content_margin.add_theme_constant_override("margin_bottom", 12)
	root_vbox.add_child(content_margin)

	var content := VBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 8)
	content_margin.add_child(content)

	return {"panel": panel, "content": content}


func _on_window_title_gui_input(event: InputEvent, win: PanelContainer) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			win.move_to_front()
			_drag_window = win
			_drag_offset = get_viewport().get_mouse_position() - win.position
			get_viewport().set_input_as_handled()
		elif _drag_window == win:
			_drag_window = null


func _toggle_window(win: PanelContainer) -> void:
	if not win:
		return
	win.visible = not win.visible
	if win.visible:
		SoundManager.play("ui_open", -4.0, 0.02)
		_clamp_window_to_viewport(win)
		win.move_to_front()
		_refresh_all_windows()
	else:
		SoundManager.play("ui_close", -5.0, 0.02)
		if _drag_window == win:
			_drag_window = null


func _clamp_window_to_viewport(win: PanelContainer) -> void:
	var vp: Viewport = get_viewport()
	if not vp:
		return
	var vp_size: Vector2 = vp.get_visible_rect().size
	var w_sz: Vector2 = win.size
	if w_sz.x < 10.0:
		w_sz = win.custom_minimum_size
	win.position = Vector2(
		clampf(win.position.x, 8.0, maxf(8.0, vp_size.x - w_sz.x - 8.0)),
		clampf(win.position.y, 48.0, maxf(48.0, vp_size.y - w_sz.y - 74.0))
	)


# --- 0. MOVEABLE MAPLESTORY CLASSIC MINI-MAP WINDOW ---

func _find_world_map() -> Node2D:
	var p := get_parent()
	if p:
		var anc := p.get_parent()
		while anc != null:
			if anc.has_method("get_map_bounds"):
				return anc as Node2D
			anc = anc.get_parent()
	var cs := get_tree().current_scene
	if cs is Node2D and cs.has_method("get_map_bounds"):
		return cs as Node2D
	return null


func _build_minimap_window() -> void:
	_minimap_window = PanelContainer.new()
	_minimap_window.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_minimap_window.custom_minimum_size = Vector2(264, 0)
	_minimap_window.position = Vector2(12, 12)
	_minimap_window.visible = true

	var frame_sb := StyleBoxFlat.new()
	frame_sb.bg_color = Color(0.08, 0.10, 0.14, 0.90)
	frame_sb.border_color = Color(0.42, 0.50, 0.64, 0.95)
	frame_sb.set_border_width_all(2)
	frame_sb.set_corner_radius_all(6)
	_minimap_window.add_theme_stylebox_override("panel", frame_sb)

	_minimap_window.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			_minimap_window.move_to_front()
	)
	add_child(_minimap_window)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 0)
	_minimap_window.add_child(root_vbox)

	# Draggable MapleStory-style header showing Region & Map Name + collapse [-] + hide [X]
	var title_bar := PanelContainer.new()
	title_bar.mouse_default_cursor_shape = Control.CURSOR_MOVE
	var bar_sb := StyleBoxFlat.new()
	bar_sb.bg_color = Color(0.14, 0.18, 0.26, 0.96)
	bar_sb.border_color = Color(0.30, 0.38, 0.52, 0.95)
	bar_sb.border_width_bottom = 1
	bar_sb.corner_radius_top_left = 4
	bar_sb.corner_radius_top_right = 4
	bar_sb.content_margin_left = 10
	bar_sb.content_margin_right = 6
	bar_sb.content_margin_top = 4
	bar_sb.content_margin_bottom = 4
	title_bar.add_theme_stylebox_override("panel", bar_sb)
	title_bar.gui_input.connect(_on_window_title_gui_input.bind(_minimap_window))
	root_vbox.add_child(title_bar)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 4)
	header.mouse_filter = Control.MOUSE_FILTER_PASS
	title_bar.add_child(header)

	var name_col := VBoxContainer.new()
	name_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_col.add_theme_constant_override("separation", 0)
	name_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(name_col)

	_minimap_region_lbl = Label.new()
	_minimap_region_lbl.text = "Tutorial Island"
	_minimap_region_lbl.add_theme_font_size_override("font_size", 10)
	_minimap_region_lbl.add_theme_color_override("font_color", Color(0.68, 0.80, 0.94))
	_minimap_region_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_col.add_child(_minimap_region_lbl)

	_minimap_name_lbl = Label.new()
	_minimap_name_lbl.text = "Sunshore Beach"
	_minimap_name_lbl.add_theme_font_size_override("font_size", 13)
	_minimap_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.78))
	_minimap_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_col.add_child(_minimap_name_lbl)

	var world_mini_btn := Button.new()
	world_mini_btn.text = "W"
	world_mini_btn.tooltip_text = "Open Continent World Map (W)"
	world_mini_btn.custom_minimum_size = Vector2(22, 20)
	world_mini_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	world_mini_btn.focus_mode = Control.FOCUS_NONE
	world_mini_btn.pressed.connect(func(): _toggle_window(_worldmap_window))
	header.add_child(world_mini_btn)

	_minimap_collapse_btn = Button.new()
	_minimap_collapse_btn.text = "-"
	_minimap_collapse_btn.custom_minimum_size = Vector2(22, 20)
	_minimap_collapse_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_minimap_collapse_btn.focus_mode = Control.FOCUS_NONE
	_minimap_collapse_btn.pressed.connect(func():
		_set_minimap_mode(1 if _minimap_mode == 0 else 0)
	)
	header.add_child(_minimap_collapse_btn)

	var hide_btn := Button.new()
	hide_btn.text = "X"
	hide_btn.custom_minimum_size = Vector2(22, 20)
	hide_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hide_btn.focus_mode = Control.FOCUS_NONE
	hide_btn.pressed.connect(func(): _set_minimap_mode(2))
	header.add_child(hide_btn)

	# Collapsible minimap body (live canvas + MapleStory legend)
	var body_margin := MarginContainer.new()
	body_margin.add_theme_constant_override("margin_left", 8)
	body_margin.add_theme_constant_override("margin_right", 8)
	body_margin.add_theme_constant_override("margin_top", 6)
	body_margin.add_theme_constant_override("margin_bottom", 6)
	root_vbox.add_child(body_margin)

	_minimap_body = VBoxContainer.new()
	_minimap_body.add_theme_constant_override("separation", 4)
	body_margin.add_child(_minimap_body)

	_minimap_canvas = Control.new()
	_minimap_canvas.set_script(MINIMAP_CANVAS_SCRIPT)
	_minimap_canvas.custom_minimum_size = Vector2(248, 114)
	_minimap_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap_body.add_child(_minimap_canvas)

	# Classic MapleStory compact dot legend bar
	var legend := HBoxContainer.new()
	legend.alignment = BoxContainer.ALIGNMENT_CENTER
	legend.add_theme_constant_override("separation", 12)
	_minimap_body.add_child(legend)

	for entry in [
		[Color(1.0, 0.92, 0.20), "You"],
		[Color(1.0, 0.24, 0.22), "Players"],
		[Color(0.28, 0.94, 0.36), "NPC"],
		[Color(1.0, 0.94, 0.68), "Portal"],
	]:
		var item := HBoxContainer.new()
		item.add_theme_constant_override("separation", 4)
		legend.add_child(item)

		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(7, 7)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.color = entry[0]
		item.add_child(dot)

		var lbl := Label.new()
		lbl.text = entry[1]
		lbl.add_theme_font_size_override("font_size", 10)
		lbl.add_theme_color_override("font_color", Color(0.78, 0.84, 0.92))
		item.add_child(lbl)

	# Bind live WorldMap & local player on next frame once WorldMap is ready
	call_deferred("_bind_minimap_to_world")


func _bind_minimap_to_world() -> void:
	var wm: Node2D = _find_world_map()
	var p := get_parent() as Node2D
	_update_minimap_header(wm, p)
	if wm and wm.has_signal("market_updated") and not wm.market_updated.is_connected(_on_market_updated):
		wm.market_updated.connect(_on_market_updated)
	if _minimap_canvas and _minimap_canvas.has_method("setup"):
		_minimap_canvas.setup(wm, p)


func _update_minimap_header(wm: Node2D, p: Node2D) -> void:
	if not wm:
		return
	var zname: String = "SunshoreBeach"
	if p and p.get("current_zone_name") != null:
		zname = str(p.get("current_zone_name"))
	if wm.has_method("get_zone_region_name") and _minimap_region_lbl:
		_minimap_region_lbl.text = wm.get_zone_region_name(zname)
	elif wm.get("region_name") != null and _minimap_region_lbl:
		_minimap_region_lbl.text = str(wm.get("region_name"))
	if wm.has_method("get_zone_display_name") and _minimap_name_lbl:
		_minimap_name_lbl.text = wm.get_zone_display_name(zname)
	elif wm.get("map_display_name") != null and _minimap_name_lbl:
		_minimap_name_lbl.text = str(wm.get("map_display_name"))


func _on_zone_changed(_zone_name: String) -> void:
	if _shop_window and _shop_window.visible:
		_shop_window.visible = false
	var wm: Node2D = _find_world_map()
	var p := get_parent() as Node2D
	_update_minimap_header(wm, p)
	if _minimap_canvas and _minimap_canvas.has_method("refresh_map_geometry"):
		_minimap_canvas.refresh_map_geometry()
	_refresh_quest_window()


func _cycle_minimap_mode() -> void:
	_set_minimap_mode((_minimap_mode + 1) % 3)


func _set_minimap_mode(mode: int) -> void:
	_minimap_mode = clampi(mode, 0, 2)
	if not _minimap_window:
		return
	if _minimap_mode == 2:
		_minimap_window.visible = false
		if _drag_window == _minimap_window:
			_drag_window = null
	else:
		_minimap_window.visible = true
		var show_body: bool = (_minimap_mode == 0)
		if _minimap_body and _minimap_body.get_parent():
			(_minimap_body.get_parent() as Control).visible = show_body
		if _minimap_collapse_btn:
			_minimap_collapse_btn.text = "-" if show_body else "+"
		_minimap_window.reset_size()
		_minimap_window.move_to_front()


# --- 1. MOVEABLE STATS WINDOW ---

func _build_stats_window() -> void:
	var win := _create_draggable_window("Character Stats", Vector2(310, 445), Vector2(28, 64))
	_stats_window = win["panel"]
	var vbox: VBoxContainer = win["content"]

	# Available Points Banner
	var ap_card := _make_card_panel()
	vbox.add_child(ap_card)

	var ap_row := HBoxContainer.new()
	ap_card.add_child(ap_row)

	var ap_title := Label.new()
	ap_title.text = "Available Stat Points"
	ap_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ap_title.add_theme_font_size_override("font_size", 13)
	ap_row.add_child(ap_title)

	_ap_badge_lbl = Label.new()
	_ap_badge_lbl.text = "0"
	_ap_badge_lbl.add_theme_font_size_override("font_size", 16)
	_ap_badge_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
	ap_row.add_child(_ap_badge_lbl)

	# Six Allocatable Attributes Card
	var attr_card := _make_card_panel()
	vbox.add_child(attr_card)

	var attr_box := VBoxContainer.new()
	attr_box.add_theme_constant_override("separation", 6)
	attr_card.add_child(attr_box)

	var stat_defs: Array = [
		["str", "Strength (STR)",     "Melee physical damage"],
		["dex", "Dexterity (DEX)",    "Bow & Crossbow damage"],
		["int", "Intelligence (INT)", "Wand & Staff Magic Attack"],
		["luk", "Luck (LUK)",         "Claw/Dagger DMG & Crit %"],
		["agi", "Agility (AGI)",      "Dodge % & Attack Speed"],
		["vit", "Vitality (VIT)",     "Max HP (+12) & Defense"],
	]

	for entry in stat_defs:
		var key: String = entry[0]
		var label_txt: String = entry[1]
		var hint_txt: String = entry[2]

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		attr_box.add_child(row)

		var name_col := VBoxContainer.new()
		name_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_col.add_theme_constant_override("separation", 0)
		row.add_child(name_col)

		var nm := Label.new()
		nm.text = label_txt
		nm.add_theme_font_size_override("font_size", 13)
		name_col.add_child(nm)

		var sub := Label.new()
		sub.text = hint_txt
		sub.add_theme_font_size_override("font_size", 10)
		sub.add_theme_color_override("font_color", Color(0.65, 0.71, 0.82))
		name_col.add_child(sub)

		var val_lbl := Label.new()
		val_lbl.text = "4"
		val_lbl.custom_minimum_size = Vector2(36, 0)
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val_lbl.add_theme_font_size_override("font_size", 15)
		val_lbl.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
		row.add_child(val_lbl)
		_stat_val_labels[key] = val_lbl

		var plus_btn := Button.new()
		plus_btn.text = "+"
		plus_btn.custom_minimum_size = Vector2(30, 28)
		plus_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		plus_btn.focus_mode = Control.FOCUS_NONE
		plus_btn.pressed.connect(_on_allocate_stat_pressed.bind(key))
		row.add_child(plus_btn)
		_stat_plus_buttons[key] = plus_btn

	# Derived Combat Summary Card
	var sum_card := _make_card_panel()
	sum_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(sum_card)

	var sum_box := VBoxContainer.new()
	sum_box.add_theme_constant_override("separation", 3)
	sum_card.add_child(sum_box)

	var sum_title := Label.new()
	sum_title.text = "Derived Combat Stats"
	sum_title.add_theme_font_size_override("font_size", 12)
	sum_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	sum_box.add_child(sum_title)

	_stat_summary_hp_lbl = Label.new()
	_stat_summary_atk_lbl = Label.new()
	_stat_summary_def_lbl = Label.new()
	_stat_summary_misc_lbl = Label.new()
	for lbl in [_stat_summary_hp_lbl, _stat_summary_atk_lbl, _stat_summary_def_lbl, _stat_summary_misc_lbl]:
		lbl.add_theme_font_size_override("font_size", 11)
		sum_box.add_child(lbl)


# --- 2. MOVEABLE EQUIPMENT WINDOW ---

func _build_equipment_window() -> void:
	var win := _create_draggable_window("Equipment", Vector2(396, 560), Vector2(352, 64))
	_equip_window = win["panel"]
	var vbox: VBoxContainer = win["content"]

	# Weapon slot card
	var wep_card := _make_card_panel()
	vbox.add_child(wep_card)

	var wep_row := HBoxContainer.new()
	wep_row.add_theme_constant_override("separation", 12)
	wep_card.add_child(wep_row)

	var wep_icon_frame := _make_slot_frame(Vector2(48, 48))
	wep_row.add_child(wep_icon_frame)

	_equip_weapon_icon = TextureRect.new()
	_equip_weapon_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_equip_weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_equip_weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_equip_weapon_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wep_icon_frame.add_child(_equip_weapon_icon)

	var wep_info := VBoxContainer.new()
	wep_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wep_info.alignment = BoxContainer.ALIGNMENT_CENTER
	wep_row.add_child(wep_info)

	var slot_tag := Label.new()
	slot_tag.text = "WEAPON SLOT"
	slot_tag.add_theme_font_size_override("font_size", 10)
	slot_tag.add_theme_color_override("font_color", Color(0.68, 0.74, 0.84))
	wep_info.add_child(slot_tag)

	_equip_weapon_name = Label.new()
	_equip_weapon_name.add_theme_font_size_override("font_size", 15)
	wep_info.add_child(_equip_weapon_name)

	_equip_weapon_sub = Label.new()
	_equip_weapon_sub.add_theme_font_size_override("font_size", 11)
	_equip_weapon_sub.add_theme_color_override("font_color", Color(0.75, 0.8, 0.88))
	wep_info.add_child(_equip_weapon_sub)

	_unequip_btn = Button.new()
	_unequip_btn.text = "Unequip"
	_unequip_btn.custom_minimum_size = Vector2(74, 30)
	_unequip_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_unequip_btn.focus_mode = Control.FOCUS_NONE
	_unequip_btn.pressed.connect(_on_unequip_pressed)
	wep_row.add_child(_unequip_btn)

	# Shield / Off-Hand slot card
	var sh_card := _make_card_panel()
	vbox.add_child(sh_card)

	var sh_row := HBoxContainer.new()
	sh_row.add_theme_constant_override("separation", 12)
	sh_card.add_child(sh_row)

	var sh_icon_frame := _make_slot_frame(Vector2(48, 48))
	sh_row.add_child(sh_icon_frame)

	_equip_shield_icon = TextureRect.new()
	_equip_shield_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_equip_shield_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_equip_shield_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_equip_shield_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sh_icon_frame.add_child(_equip_shield_icon)

	var sh_info := VBoxContainer.new()
	sh_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sh_info.alignment = BoxContainer.ALIGNMENT_CENTER
	sh_row.add_child(sh_info)

	var sh_tag := Label.new()
	sh_tag.text = "SHIELD / OFF-HAND"
	sh_tag.add_theme_font_size_override("font_size", 10)
	sh_tag.add_theme_color_override("font_color", Color(0.68, 0.74, 0.84))
	sh_info.add_child(sh_tag)

	_equip_shield_name = Label.new()
	_equip_shield_name.add_theme_font_size_override("font_size", 15)
	sh_info.add_child(_equip_shield_name)

	_equip_shield_sub = Label.new()
	_equip_shield_sub.add_theme_font_size_override("font_size", 11)
	_equip_shield_sub.add_theme_color_override("font_color", Color(0.75, 0.8, 0.88))
	sh_info.add_child(_equip_shield_sub)

	_unequip_shield_btn = Button.new()
	_unequip_shield_btn.text = "Unequip"
	_unequip_shield_btn.custom_minimum_size = Vector2(74, 30)
	_unequip_shield_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_unequip_shield_btn.focus_mode = Control.FOCUS_NONE
	_unequip_shield_btn.pressed.connect(_on_unequip_shield_pressed)
	sh_row.add_child(_unequip_shield_btn)

	# MapleStory-style Clothing & Armor Slots (unequipped = All-White Pajamas!)
	var gear_grid := GridContainer.new()
	gear_grid.columns = 2
	gear_grid.add_theme_constant_override("h_separation", 6)
	gear_grid.add_theme_constant_override("v_separation", 6)
	vbox.add_child(gear_grid)

	_armor_slot_ui.clear()
	var slot_defs: Array = [
		["hat", "Hat"],
		["cape", "Cape"],
		["top", "Top"],
		["overall", "Overall"],
		["bottom", "Bottom"],
		["gloves", "Gloves"],
		["shoes", "Shoes"],
	]
	for sd in slot_defs:
		var skey: String = sd[0]
		var sdisp: String = sd[1]
		var slot_card := _make_card_panel()
		slot_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gear_grid.add_child(slot_card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		slot_card.add_child(row)

		var ic_frame := _make_slot_frame(Vector2(30, 30))
		row.add_child(ic_frame)

		var ic := TextureRect.new()
		ic.set_anchors_preset(Control.PRESET_FULL_RECT)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic_frame.add_child(ic)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 0)
		row.add_child(info)

		var tag := Label.new()
		tag.text = sdisp.to_upper()
		tag.add_theme_font_size_override("font_size", 9)
		tag.add_theme_color_override("font_color", Color(0.64, 0.78, 0.94))
		info.add_child(tag)

		var nm := Label.new()
		nm.text = "None"
		nm.clip_text = true
		nm.add_theme_font_size_override("font_size", 11)
		info.add_child(nm)

		var ubtn := Button.new()
		ubtn.text = "×"
		ubtn.tooltip_text = "Unequip %s" % sdisp
		ubtn.custom_minimum_size = Vector2(24, 24)
		ubtn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ubtn.focus_mode = Control.FOCUS_NONE
		ubtn.disabled = true
		ubtn.pressed.connect(func():
			var pl := get_parent()
			if pl and pl.has_method("unequip_armor"):
				SoundManager.play("unequip", -2.0, 0.04)
				pl.unequip_armor(skey)
		)
		row.add_child(ubtn)

		_armor_slot_ui[skey] = {"icon": ic, "name": nm, "btn": ubtn}

	# Live combat stats card
	var stats_card := _make_card_panel()
	stats_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(stats_card)

	var stats_box := VBoxContainer.new()
	stats_box.add_theme_constant_override("separation", 3)
	stats_card.add_child(stats_box)

	var stats_title := Label.new()
	stats_title.text = "Active Gear Stats"
	stats_title.add_theme_font_size_override("font_size", 13)
	stats_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	stats_box.add_child(stats_title)

	_stats_dmg_lbl = Label.new()
	_stats_spd_lbl = Label.new()
	_stats_box_lbl = Label.new()
	_stats_def_lbl = Label.new()
	for lbl in [_stats_dmg_lbl, _stats_spd_lbl, _stats_box_lbl, _stats_def_lbl]:
		lbl.add_theme_font_size_override("font_size", 11)
		stats_box.add_child(lbl)


# --- 3. MOVEABLE INVENTORY WINDOW ---

func _build_inventory_window() -> void:
	var win := _create_draggable_window("Inventory", Vector2(420, 470), Vector2(720, 64))
	_inv_window = win["panel"]
	var vbox: VBoxContainer = win["content"]

	# Blits Currency Bar at top of Inventory
	var blit_card := _make_card_panel()
	vbox.add_child(blit_card)

	var blit_row := HBoxContainer.new()
	blit_row.add_theme_constant_override("separation", 8)
	blit_card.add_child(blit_row)

	var blit_ic := TextureRect.new()
	blit_ic.texture = ICON_BLIT
	blit_ic.custom_minimum_size = Vector2(20, 20)
	blit_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	blit_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	blit_ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	blit_row.add_child(blit_ic)

	_inv_blits_lbl = Label.new()
	_inv_blits_lbl.text = "0 Blits"
	_inv_blits_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inv_blits_lbl.add_theme_font_size_override("font_size", 14)
	_inv_blits_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	blit_row.add_child(_inv_blits_lbl)

	var z_hint := Label.new()
	z_hint.text = "Press [Z] to loot drops"
	z_hint.add_theme_font_size_override("font_size", 11)
	z_hint.add_theme_color_override("font_color", Color(0.68, 0.76, 0.88))
	blit_row.add_child(z_hint)

	# Classic MapleStory Inventory Tabs: Equip | Use | Etc
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 6)
	vbox.add_child(tab_row)

	_inv_tab_buttons.clear()
	var tab_names: Array[String] = ["Equip", "Use", "Etc"]
	for t_idx in range(tab_names.size()):
		var tbtn := Button.new()
		tbtn.text = tab_names[t_idx]
		tbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tbtn.focus_mode = Control.FOCUS_NONE
		tbtn.pressed.connect(func():
			_inv_active_tab = t_idx
			_selected_inv_slot = -1
			_refresh_inventory_window()
		)
		tab_row.add_child(tbtn)
		_inv_tab_buttons.append(tbtn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(grid)

	_inv_slot_buttons.clear()
	_inv_slot_icons.clear()
	_inv_slot_labels.clear()
	_inv_slot_counts.clear()

	for i in range(24):
		var slot_btn := Button.new()
		slot_btn.custom_minimum_size = Vector2(86, 56)
		slot_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_btn.focus_mode = Control.FOCUS_NONE
		slot_btn.pressed.connect(_on_inv_slot_pressed.bind(i))
		slot_btn.gui_input.connect(_on_inv_slot_gui_input.bind(i))
		grid.add_child(slot_btn)

		var inner := VBoxContainer.new()
		inner.set_anchors_preset(Control.PRESET_FULL_RECT)
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_theme_constant_override("separation", 1)
		slot_btn.add_child(inner)

		var icon_rect := TextureRect.new()
		icon_rect.custom_minimum_size = Vector2(28, 28)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(icon_rect)

		var name_lbl := Label.new()
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.clip_text = true
		name_lbl.add_theme_font_size_override("font_size", 10)
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(name_lbl)

		var count_lbl := Label.new()
		count_lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		count_lbl.offset_left = -38.0
		count_lbl.offset_top = 2.0
		count_lbl.offset_right = -4.0
		count_lbl.offset_bottom = 16.0
		count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count_lbl.add_theme_font_size_override("font_size", 10)
		count_lbl.add_theme_constant_override("outline_size", 3)
		count_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
		count_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.55))
		count_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_btn.add_child(count_lbl)

		_inv_slot_buttons.append(slot_btn)
		_inv_slot_icons.append(icon_rect)
		_inv_slot_labels.append(name_lbl)
		_inv_slot_counts.append(count_lbl)

	# Selected item details & Equip button
	var detail_card := _make_card_panel()
	detail_card.custom_minimum_size = Vector2(0, 88)
	vbox.add_child(detail_card)

	var detail_row := HBoxContainer.new()
	detail_row.add_theme_constant_override("separation", 10)
	detail_card.add_child(detail_row)

	var detail_text := VBoxContainer.new()
	detail_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_text.add_theme_constant_override("separation", 2)
	detail_row.add_child(detail_text)

	_detail_name_lbl = Label.new()
	_detail_name_lbl.add_theme_font_size_override("font_size", 14)
	_detail_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5))
	detail_text.add_child(_detail_name_lbl)

	_detail_desc_lbl = Label.new()
	_detail_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_desc_lbl.add_theme_font_size_override("font_size", 11)
	_detail_desc_lbl.add_theme_color_override("font_color", Color(0.8, 0.84, 0.9))
	detail_text.add_child(_detail_desc_lbl)

	_detail_stats_lbl = Label.new()
	_detail_stats_lbl.add_theme_font_size_override("font_size", 11)
	_detail_stats_lbl.add_theme_color_override("font_color", Color(0.7, 0.95, 0.78))
	detail_text.add_child(_detail_stats_lbl)

	var action_col := VBoxContainer.new()
	action_col.add_theme_constant_override("separation", 4)
	action_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	detail_row.add_child(action_col)

	_inv_equip_btn = Button.new()
	_inv_equip_btn.text = "Equip"
	_inv_equip_btn.custom_minimum_size = Vector2(92, 30)
	_inv_equip_btn.focus_mode = Control.FOCUS_NONE
	_inv_equip_btn.pressed.connect(_on_inv_equip_pressed)
	action_col.add_child(_inv_equip_btn)

	var drop_row := HBoxContainer.new()
	drop_row.add_theme_constant_override("separation", 4)
	action_col.add_child(drop_row)

	_inv_drop_spin = SpinBox.new()
	_inv_drop_spin.min_value = 1
	_inv_drop_spin.max_value = 999
	_inv_drop_spin.step = 1
	_inv_drop_spin.rounded = true
	_inv_drop_spin.value = 1
	_inv_drop_spin.custom_minimum_size = Vector2(58, 26)
	_inv_drop_spin.visible = false
	drop_row.add_child(_inv_drop_spin)

	_inv_drop_btn = Button.new()
	_inv_drop_btn.text = "Drop"
	_inv_drop_btn.custom_minimum_size = Vector2(54, 26)
	_inv_drop_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inv_drop_btn.focus_mode = Control.FOCUS_NONE
	_inv_drop_btn.pressed.connect(_on_inv_drop_pressed)
	drop_row.add_child(_inv_drop_btn)


# --- 4. MOVEABLE KEY SETTINGS WINDOW ---

const DISPLAY_CFG_PATH: String = "user://display_settings.cfg"
const RESOLUTION_PRESETS: Array = [
	{"label": "Default (1152x648)", "size": Vector2i(1152, 648), "zoom": 1.0},
	{"label": "HD (1280x720)", "size": Vector2i(1280, 720), "zoom": 1.08},
	{"label": "HD+ (1600x900)", "size": Vector2i(1600, 900), "zoom": 1.25},
	{"label": "Full HD (1920x1080)", "size": Vector2i(1920, 1080), "zoom": 1.40},
]
var _res_option: OptionButton = null
var _fullscreen_check: CheckButton = null


func _build_keybind_window() -> void:
	var win := _create_draggable_window("Game Settings & Keys", Vector2(390, 500), Vector2(380, 64))
	_keybind_window = win["panel"]
	var vbox: VBoxContainer = win["content"]

	# --- DISPLAY & RESOLUTION SCALING CARD ---
	var disp_card := _make_card_panel()
	vbox.add_child(disp_card)
	var dbox := VBoxContainer.new()
	dbox.add_theme_constant_override("separation", 6)
	disp_card.add_child(dbox)

	var disp_hdr := Label.new()
	disp_hdr.text = "DISPLAY & RESOLUTION"
	disp_hdr.add_theme_font_size_override("font_size", 11)
	disp_hdr.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0))
	dbox.add_child(disp_hdr)

	var res_row := HBoxContainer.new()
	res_row.add_theme_constant_override("separation", 8)
	dbox.add_child(res_row)

	var res_lbl := Label.new()
	res_lbl.text = "Resolution"
	res_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	res_row.add_child(res_lbl)

	_res_option = OptionButton.new()
	_res_option.custom_minimum_size = Vector2(185, 0)
	_res_option.focus_mode = Control.FOCUS_NONE
	for p_item in RESOLUTION_PRESETS:
		_res_option.add_item(str(p_item["label"]))
	_res_option.item_selected.connect(func(idx: int):
		SoundManager.play("ui_click", -4.0, 0.03)
		_apply_display_settings(idx, _fullscreen_check.button_pressed if _fullscreen_check else false, true)
	)
	res_row.add_child(_res_option)

	var fs_row := HBoxContainer.new()
	dbox.add_child(fs_row)

	var fs_lbl := Label.new()
	fs_lbl.text = "Fullscreen Mode"
	fs_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fs_row.add_child(fs_lbl)

	_fullscreen_check = CheckButton.new()
	_fullscreen_check.focus_mode = Control.FOCUS_NONE
	_fullscreen_check.toggled.connect(func(on: bool):
		SoundManager.play("ui_click", -4.0, 0.03)
		var ridx: int = _res_option.selected if _res_option else 0
		_apply_display_settings(ridx, on, true)
	)
	fs_row.add_child(_fullscreen_check)

	# --- KEYBINDS ---
	var kb_hdr := Label.new()
	kb_hdr.text = "KEYBINDS"
	kb_hdr.add_theme_font_size_override("font_size", 11)
	kb_hdr.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0))
	vbox.add_child(kb_hdr)

	var kb_scroll := ScrollContainer.new()
	kb_scroll.custom_minimum_size = Vector2(0, 250)
	kb_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(kb_scroll)

	var kb_list := VBoxContainer.new()
	kb_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kb_list.add_theme_constant_override("separation", 4)
	kb_scroll.add_child(kb_list)

	for action in KeybindManager.DEFAULT_BINDS.keys():
		var row := HBoxContainer.new()
		kb_list.add_child(row)

		var lbl := Label.new()
		lbl.text = KeybindManager.ACTION_LABELS.get(action, action)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(120, 0)
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(_start_rebind.bind(action))
		row.add_child(btn)
		_action_buttons[action] = btn

	var bottom_row := HBoxContainer.new()
	bottom_row.add_theme_constant_override("separation", 10)
	vbox.add_child(bottom_row)

	var reset_btn := Button.new()
	reset_btn.text = "Reset Keys"
	reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_btn.focus_mode = Control.FOCUS_NONE
	reset_btn.pressed.connect(_on_reset_pressed)
	bottom_row.add_child(reset_btn)

	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(_toggle_keybind_menu)
	bottom_row.add_child(close_btn)

	_load_display_settings()
	_refresh_keybind_buttons()


func _load_display_settings() -> void:
	var cfg := ConfigFile.new()
	var ridx: int = 0
	var is_fs: bool = false
	if cfg.load(DISPLAY_CFG_PATH) == OK:
		ridx = clampi(int(cfg.get_value("display", "resolution_index", 0)), 0, RESOLUTION_PRESETS.size() - 1)
		is_fs = bool(cfg.get_value("display", "fullscreen", false))
	if _res_option:
		_res_option.select(ridx)
	if _fullscreen_check:
		_fullscreen_check.set_pressed_no_signal(is_fs)
	if ridx != 0 or is_fs:
		_apply_display_settings(ridx, is_fs, false)


func _apply_display_settings(res_idx: int, fullscreen: bool, save_to_disk: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var idx: int = clampi(res_idx, 0, RESOLUTION_PRESETS.size() - 1)
	var preset: Dictionary = RESOLUTION_PRESETS[idx]
	var target_size: Vector2i = preset["size"]
	var target_zoom: float = float(preset["zoom"])

	var root_win := get_tree().root
	if root_win:
		root_win.content_scale_size = target_size
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(target_size)
		var scr: int = DisplayServer.window_get_current_screen()
		var scr_pos: Vector2i = DisplayServer.screen_get_position(scr)
		var scr_sz: Vector2i = DisplayServer.screen_get_size(scr)
		DisplayServer.window_set_position(scr_pos + (scr_sz - target_size) / 2)

	var p := get_parent()
	if p and p.get("camera") is Camera2D:
		var cam: Camera2D = p.get("camera")
		cam.zoom = Vector2(target_zoom, target_zoom)

	if save_to_disk:
		var cfg := ConfigFile.new()
		cfg.set_value("display", "resolution_index", idx)
		cfg.set_value("display", "fullscreen", fullscreen)
		cfg.save(DISPLAY_CFG_PATH)


func _toggle_keybind_menu() -> void:
	_listening_action = ""
	_toggle_window(_keybind_window)
	_refresh_keybind_buttons()


func _start_rebind(action: String) -> void:
	_listening_action = action
	_refresh_keybind_buttons()


func _on_reset_pressed() -> void:
	_listening_action = ""
	KeybindManager.reset_to_defaults()
	_refresh_keybind_buttons()
	_refresh_top_button_labels()


func _refresh_top_button_labels() -> void:
	var p := get_parent()
	var ap: int = p.stat_points if p else 0
	var sp: int = p.skill_points if p else 0
	if _map_btn:
		_map_btn.text = "Map (%s)" % KeybindManager.get_key_name("toggle_minimap")
	if _worldmap_btn:
		_worldmap_btn.text = "World (%s)" % KeybindManager.get_key_name("toggle_worldmap")
	if _quest_btn:
		_quest_btn.text = "Quests (%s)" % KeybindManager.get_key_name("toggle_quests")
	if _stats_btn:
		var k_stats: String = KeybindManager.get_key_name("toggle_stats")
		_stats_btn.text = ("Stats (%s) [+%d]" % [k_stats, ap]) if ap > 0 else ("Stats (%s)" % k_stats)
	if _skills_btn:
		var k_sk: String = KeybindManager.get_key_name("toggle_skills")
		_skills_btn.text = ("Skills (%s) [+%d]" % [k_sk, sp]) if sp > 0 else ("Skills (%s)" % k_sk)
	if _hud_first_aid_btn:
		_hud_first_aid_btn.text = "[%s] First Aide" % KeybindManager.get_key_name("skill_first_aid")
	if _hud_mana_convert_btn:
		_hud_mana_convert_btn.text = "[%s] MP Aide" % KeybindManager.get_key_name("skill_mana_convert")
	if _equip_btn:
		_equip_btn.text = "Equip (%s)" % KeybindManager.get_key_name("toggle_equipment")
	if _inv_btn:
		_inv_btn.text = "Inv (%s)" % KeybindManager.get_key_name("toggle_inventory")


func _refresh_keybind_buttons() -> void:
	for action in _action_buttons.keys():
		var btn: Button = _action_buttons[action]
		if action == _listening_action:
			btn.text = "Press any key..."
		else:
			btn.text = KeybindManager.get_key_name(action)


func _on_stats_changed() -> void:
	_refresh()
	_refresh_all_windows()
	_refresh_top_button_labels()


func _on_gear_changed(_gear = null) -> void:
	_refresh()
	_refresh_all_windows()


func _on_inventory_changed() -> void:
	_refresh()
	_refresh_all_windows()


func _on_allocate_stat_pressed(stat_key: String) -> void:
	var player := get_parent()
	if player and player.has_method("allocate_stat"):
		player.allocate_stat(stat_key)


func _on_unequip_pressed() -> void:
	var player := get_parent()
	if player and player.has_method("unequip_weapon"):
		player.unequip_weapon()


func _on_unequip_shield_pressed() -> void:
	var player := get_parent()
	if player and player.has_method("unequip_shield"):
		player.unequip_shield()


func _on_inv_slot_pressed(local_idx: int) -> void:
	_on_inv_slot_click_sfx()
	_selected_inv_slot = _inv_active_tab * 24 + local_idx
	_refresh_inventory_window()


func _on_inv_slot_click_sfx() -> void:
	SoundManager.play("ui_click", -6.0, 0.04)


func _on_inv_slot_gui_input(event: InputEvent, local_idx: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.double_click:
		_selected_inv_slot = _inv_active_tab * 24 + local_idx
		_on_inv_equip_pressed()


func _on_inv_drop_pressed() -> void:
	var player := get_parent()
	if not player or _selected_inv_slot < 0 or _selected_inv_slot >= player.inventory.size():
		return
	var slot = player.inventory[_selected_inv_slot]
	if not (slot is Dictionary) or slot.get("item") == null:
		return
	var cnt: int = int(slot.get("count", 1))
	var drop_qty: int = 1
	if cnt > 1 and _inv_drop_spin:
		drop_qty = clampi(int(round(_inv_drop_spin.value)), 1, cnt)
	if player.has_method("drop_item_slot"):
		player.drop_item_slot(_selected_inv_slot, drop_qty)
		_refresh_all_windows()


func _on_inv_equip_pressed() -> void:
	var player := get_parent()
	if not player or _selected_inv_slot < 0 or _selected_inv_slot >= player.inventory.size():
		return
	var slot = player.inventory[_selected_inv_slot]
	if slot is Dictionary and slot.get("item") is AmmoData:
		if player.has_method("prioritize_ammo_slot") and player.prioritize_ammo_slot(_selected_inv_slot):
			_selected_inv_slot = -1
			_refresh_all_windows()
	elif slot is Dictionary and slot.get("item") is ItemData:
		var it := slot["item"] as ItemData
		if it.category == "consumable" and player.has_method("use_consumable_slot"):
			player.use_consumable_slot(_selected_inv_slot)
			_refresh_all_windows()
	elif player.has_method("equip_from_inventory"):
		if player.equip_from_inventory(_selected_inv_slot):
			SoundManager.play("equip", -2.0, 0.04)
			_refresh_all_windows()


func _refresh_all_windows() -> void:
	_refresh_stats_window()
	_refresh_skills_window()
	_refresh_equipment_window()
	_refresh_inventory_window()
	_refresh_quest_window()
	_refresh_shop_window()


func _refresh_stats_window() -> void:
	var p := get_parent()
	if not p or not _ap_badge_lbl or _stat_val_labels.is_empty():
		return

	var ap: int = p.stat_points
	_ap_badge_lbl.text = str(ap)
	_ap_badge_lbl.add_theme_color_override(
		"font_color",
		Color(1.0, 0.88, 0.35) if ap > 0 else Color(0.65, 0.68, 0.75)
	)

	var vals: Dictionary = {
		"str": p.stat_str,
		"dex": p.stat_dex,
		"int": p.stat_int,
		"luk": p.stat_luk,
		"agi": p.stat_agi,
		"vit": p.stat_vit,
	}
	for key in vals.keys():
		if _stat_val_labels.has(key):
			(_stat_val_labels[key] as Label).text = str(vals[key])
		if _stat_plus_buttons.has(key):
			(_stat_plus_buttons[key] as Button).disabled = (ap <= 0)

	var weapon: WeaponData = p._get_active_weapon()
	var cd_ms: int = p.get_attack_cooldown_ms()
	var aps: float = 1000.0 / float(maxi(1, cd_ms))
	var matk_total: int = p.get_total_magic_attack()
	var matk_part: String = ("  |  MATK: %d" % matk_total) if matk_total > 0 else ""

	_stat_summary_hp_lbl.text = "Lv.%d  |  HP: %d / %d" % [p.level, p.current_hp, p.max_hp]
	_stat_summary_atk_lbl.text = "WATK: %d%s  |  DMG: %d-%d" % [weapon.weapon_attack, matk_part, p.min_damage, p.max_damage]
	_stat_summary_def_lbl.text = "DEF: %d  |  Block: %.1f%%  |  Dodge: %.2f%%" % [
		p.get_total_defense(),
		p.get_shield_block_chance(12) * 100.0,
		p.get_total_dodge_chance() * 100.0
	]
	_stat_summary_misc_lbl.text = "Attack Speed: %.2f /s  |  Crit: %.1f%%" % [
		aps,
		p.get_total_crit_chance() * 100.0
	]


func _refresh_equipment_window() -> void:
	var p := get_parent()
	if not p or not _equip_weapon_icon or not _equip_shield_icon:
		return

	var weapon: WeaponData = p._get_active_weapon()
	var is_unarmed: bool = weapon.is_unarmed
	var cd_ms: int = p.get_attack_cooldown_ms()
	var aps: float = 1000.0 / float(maxi(1, cd_ms))

	_equip_weapon_icon.texture = weapon.icon
	_equip_weapon_name.text = weapon.weapon_name
	_equip_weapon_sub.text = "Unarmed (5% Power)" if is_unarmed else weapon.weapon_category
	_unequip_btn.disabled = is_unarmed

	var shield: ShieldData = p.equipped_shield
	if shield != null:
		_equip_shield_icon.texture = shield.icon
		_equip_shield_name.text = shield.shield_name
		_equip_shield_sub.text = "+%d DEF (Equipped)" % shield.defense
		_unequip_shield_btn.disabled = false
	else:
		_equip_shield_icon.texture = null
		_equip_shield_name.text = "None"
		_equip_shield_sub.text = "Blocked by 2H weapon" if weapon.is_two_handed else "Pairs with 1H weapons"
		_unequip_shield_btn.disabled = true

	var armor_dict: Dictionary = p.equipped_armor if p.get("equipped_armor") is Dictionary else {}
	var has_overall: bool = armor_dict.get("overall") is ArmorData
	for skey in _armor_slot_ui.keys():
		var ui: Dictionary = _armor_slot_ui[skey]
		var ic: TextureRect = ui["icon"]
		var nm: Label = ui["name"]
		var ubtn: Button = ui["btn"]
		var piece = armor_dict.get(skey, null)
		if piece is ArmorData:
			var ar := piece as ArmorData
			ic.texture = ar.icon
			nm.text = ar.armor_name
			nm.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
			ubtn.disabled = false
		else:
			ic.texture = null
			if has_overall and (skey == "top" or skey == "bottom"):
				nm.text = "(Overall)"
				nm.add_theme_color_override("font_color", Color(0.62, 0.72, 0.88))
			elif skey == "top":
				nm.text = "Tank Top"
				nm.add_theme_color_override("font_color", Color(0.72, 0.78, 0.86))
			elif skey == "bottom":
				nm.text = "White Boxers"
				nm.add_theme_color_override("font_color", Color(0.72, 0.78, 0.86))
			elif skey == "shoes":
				nm.text = "Barefoot"
				nm.add_theme_color_override("font_color", Color(0.72, 0.78, 0.86))
			else:
				nm.text = "Empty"
				nm.add_theme_color_override("font_color", Color(0.55, 0.58, 0.65))
			ubtn.disabled = true

	var matk_total: int = p.get_total_magic_attack()
	var matk_str: String = ("  |  MATK: %d" % matk_total) if matk_total > 0 else ""
	_stats_dmg_lbl.text = "WATK: %d%s  |  Phys DMG: %d-%d%s" % [
		weapon.weapon_attack,
		matk_str,
		p.min_damage,
		p.max_damage,
		(" (Sw %.2fx/St %.2fx)" % [weapon.swing_damage_mult, weapon.stab_damage_mult]) if weapon.has_swing_and_stab else ""
	]
	_stats_spd_lbl.text = "Attack Speed: %s — %.2f /s (%d ms)" % [weapon.attack_speed_label, aps, cd_ms]
	if weapon.is_ranged:
		var ammo_txt: String = ""
		if weapon.ammo_type != "":
			var active_ammo: AmmoData = p.get_active_ammo(weapon.ammo_type)
			var active_name: String = (" [%s]" % active_ammo.ammo_name) if active_ammo != null else " [Empty]"
			ammo_txt = "  |  Ammo: %d%s" % [p.get_ammo_count(weapon.ammo_type), active_name]
		_stats_box_lbl.text = "Range: %d px%s" % [int(weapon.projectile_range), ammo_txt]
	else:
		_stats_box_lbl.text = "Swing Reach: %d x %d px" % [int(weapon.attack_box_size.x), int(weapon.attack_box_size.y)]
	_stats_def_lbl.text = "DEF %d | Block %.1f%% | Dodge %.2f%% | Crit %.1f%%" % [
		p.get_total_defense(),
		p.get_shield_block_chance(12) * 100.0,
		p.get_total_dodge_chance() * 100.0,
		p.get_total_crit_chance() * 100.0
	]


func _refresh_inventory_window() -> void:
	var p := get_parent()
	if not p or _inv_slot_buttons.is_empty():
		return

	if _inv_blits_lbl:
		_inv_blits_lbl.text = p.format_blits(p.blits)

	var inv: Array = p.inventory
	var tab_names: Array[String] = ["Equip", "Use", "Etc"]
	for t_i in range(_inv_tab_buttons.size()):
		var used_c: int = 0
		var ts: int = t_i * 24
		for k in range(ts, mini(inv.size(), ts + 24)):
			if inv[k] != null:
				used_c += 1
		_inv_tab_buttons[t_i].text = "%s (%d)" % [tab_names[t_i], used_c]
		_inv_tab_buttons[t_i].modulate = Color(1.18, 1.12, 0.82) if t_i == _inv_active_tab else Color(0.80, 0.83, 0.88)

	var tab_start: int = _inv_active_tab * 24
	for local_i in range(_inv_slot_buttons.size()):
		var global_i: int = tab_start + local_i
		var slot = inv[global_i] if global_i < inv.size() else null
		var btn: Button = _inv_slot_buttons[local_i]
		var icon_rect: TextureRect = _inv_slot_icons[local_i]
		var lbl: Label = _inv_slot_labels[local_i]
		var cnt_lbl: Label = _inv_slot_counts[local_i]

		if slot is Dictionary and slot.get("item") != null:
			var item: Resource = slot["item"]
			var cnt: int = int(slot.get("count", 1))
			if item is WeaponData:
				icon_rect.texture = (item as WeaponData).icon
				lbl.text = (item as WeaponData).weapon_name
				cnt_lbl.text = ""
			elif item is ShieldData:
				icon_rect.texture = (item as ShieldData).icon
				lbl.text = (item as ShieldData).shield_name
				cnt_lbl.text = ""
			elif item is ArmorData:
				icon_rect.texture = (item as ArmorData).icon
				lbl.text = (item as ArmorData).armor_name
				cnt_lbl.text = ""
			elif item is AmmoData:
				icon_rect.texture = (item as AmmoData).icon
				lbl.text = (item as AmmoData).ammo_name
				cnt_lbl.text = "x%d" % cnt
			elif item is ItemData:
				icon_rect.texture = (item as ItemData).icon
				lbl.text = (item as ItemData).item_name
				cnt_lbl.text = "x%d" % cnt
			else:
				icon_rect.texture = null
				lbl.text = ""
				cnt_lbl.text = ""
		else:
			icon_rect.texture = null
			lbl.text = ""
			cnt_lbl.text = ""

		btn.modulate = Color(1.15, 1.12, 0.85) if global_i == _selected_inv_slot else Color.WHITE

	# Keep selection within the currently active MapleStory tab!
	var in_tab: bool = (_selected_inv_slot >= tab_start and _selected_inv_slot < tab_start + 24)
	if not in_tab or _selected_inv_slot >= inv.size() or inv[_selected_inv_slot] == null:
		_selected_inv_slot = -1
		for local_i in range(24):
			var gi: int = tab_start + local_i
			if gi < inv.size() and inv[gi] != null:
				_selected_inv_slot = gi
				_inv_slot_buttons[local_i].modulate = Color(1.15, 1.12, 0.85)
				break

	if _selected_inv_slot >= 0 and _selected_inv_slot < inv.size() and inv[_selected_inv_slot] is Dictionary:
		var sel_slot: Dictionary = inv[_selected_inv_slot]
		var item: Resource = sel_slot.get("item")
		var cnt: int = int(sel_slot.get("count", 1))
		if _inv_drop_btn:
			_inv_drop_btn.disabled = false
		if _inv_drop_spin:
			_inv_drop_spin.visible = (cnt > 1)
			_inv_drop_spin.max_value = maxi(1, cnt)
			_inv_drop_spin.value = clampf(_inv_drop_spin.value, 1.0, float(maxi(1, cnt)))
		if item is WeaponData:
			var w := item as WeaponData
			var cd_ms: int = w.get_effective_cooldown_ms()
			var aps: float = 1000.0 / float(maxi(1, cd_ms))
			_detail_name_lbl.text = "%s  [%s]" % [w.weapon_name, w.weapon_category]
			_detail_desc_lbl.text = w.description
			var atk_header: String = ("WATK %d | MATK %d" % [w.weapon_attack, w.magic_attack]) if w.magic_attack > 0 else ("WATK %d" % w.weapon_attack)
			var spd_tag: String = w.attack_speed_label
			if w.is_ranged:
				_detail_stats_lbl.text = "%s | DMG %d-%d | %s | Range %d%s" % [
					atk_header, w.min_damage, w.max_damage, spd_tag, int(w.projectile_range),
					" | Ground Only" if not w.can_attack_in_air else ""
				]
			elif w.has_swing_and_stab:
				_detail_stats_lbl.text = "%s | DMG %d-%d | %s | Sw %.2fx / St %.2fx" % [
					atk_header, w.min_damage, w.max_damage, spd_tag, w.swing_damage_mult, w.stab_damage_mult
				]
			else:
				_detail_stats_lbl.text = "%s | DMG %d-%d | %s | Reach %dx%d" % [
					atk_header, w.min_damage, w.max_damage, spd_tag, int(w.attack_box_size.x), int(w.attack_box_size.y)
				]
			_inv_equip_btn.text = "Equip"
			_inv_equip_btn.disabled = false
		elif item is ShieldData:
			var s := item as ShieldData
			_detail_name_lbl.text = "%s  [Shield]" % s.shield_name
			_detail_desc_lbl.text = s.description
			_detail_stats_lbl.text = "DEF +%d  |  Block 3%%-20%% (+i-frame)  |  Pairs with 1H" % s.defense
			_inv_equip_btn.text = "Equip"
			_inv_equip_btn.disabled = false
		elif item is ArmorData:
			var ar := item as ArmorData
			_detail_name_lbl.text = "%s  [%s]" % [ar.armor_name, ar.slot_type.capitalize()]
			_detail_desc_lbl.text = ar.description
			var parts: Array[String] = []
			if ar.defense > 0: parts.append("DEF +%d" % ar.defense)
			if ar.bonus_hp > 0: parts.append("MaxHP +%d" % ar.bonus_hp)
			if ar.bonus_mp > 0: parts.append("MaxMP +%d" % ar.bonus_mp)
			if ar.bonus_atk > 0: parts.append("ATK +%d" % ar.bonus_atk)
			if ar.bonus_str > 0: parts.append("STR +%d" % ar.bonus_str)
			if ar.bonus_dex > 0: parts.append("DEX +%d" % ar.bonus_dex)
			if ar.bonus_int > 0: parts.append("INT +%d" % ar.bonus_int)
			if ar.bonus_luk > 0: parts.append("LUK +%d" % ar.bonus_luk)
			if ar.bonus_agi > 0: parts.append("AGI +%d" % ar.bonus_agi)
			if ar.bonus_vit > 0: parts.append("VIT +%d" % ar.bonus_vit)
			_detail_stats_lbl.text = " | ".join(parts) if not parts.is_empty() else "Cosmetic Clothing"
			_inv_equip_btn.text = "Equip"
			_inv_equip_btn.disabled = false
		elif item is AmmoData:
			var a := item as AmmoData
			var active_ammo: AmmoData = p.get_active_ammo(a.ammo_type)
			var is_first: bool = (active_ammo == a)
			_detail_name_lbl.text = "%s  (%d / %d)" % [a.ammo_name, cnt, a.max_stack]
			_detail_desc_lbl.text = a.description
			_detail_stats_lbl.text = "Ammo ATK +%d  |  %s" % [
				a.bonus_damage,
				"Active (used first)" if is_first else "Click 'Use First' to prioritize"
			]
			_inv_equip_btn.text = "Active" if is_first else "Use First"
			_inv_equip_btn.disabled = is_first
		elif item is ItemData:
			var it := item as ItemData
			_detail_name_lbl.text = "%s  (%d / %d)" % [it.item_name, cnt, it.max_stack]
			_detail_desc_lbl.text = it.description
			var wm := _find_world_map()
			var live_str: String = "Intrinsic: %s" % p.format_blits(it.intrinsic_value)
			if wm and wm.get("shop_economy") != null:
				var econ: ShopEconomy = wm.get("shop_economy")
				if ShopEconomy.CATALOG.has(it.item_id):
					var live_p: int = econ.get_vendor_sell_price(it.item_id)
					var trend: String = econ.get_market_trend_label(it.item_id)
					live_str = "Intrinsic: %s | Shop Buys: %s (%s)" % [
						p.format_blits(it.intrinsic_value),
						p.format_blits(live_p),
						trend
					]
			if it.category == "consumable":
				_detail_stats_lbl.text = live_str
				_inv_equip_btn.text = "Use"
				_inv_equip_btn.disabled = false
			else:
				_detail_stats_lbl.text = live_str
				_inv_equip_btn.text = "Sell at Shop"
				_inv_equip_btn.disabled = true
	else:
		_detail_name_lbl.text = "%s Tab" % tab_names[_inv_active_tab]
		_detail_desc_lbl.text = "No item selected. Drop items onto the floor for other players to pick up with [Z]!"
		_detail_stats_lbl.text = ""
		_inv_equip_btn.text = "Equip"
		_inv_equip_btn.disabled = true
		if _inv_drop_btn:
			_inv_drop_btn.disabled = true
		if _inv_drop_spin:
			_inv_drop_spin.visible = false


func _make_card_panel() -> PanelContainer:
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.15, 0.19, 0.95)
	sb.border_color = Color(0.28, 0.31, 0.38, 1.0)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	card.add_theme_stylebox_override("panel", sb)
	return card


func _make_slot_frame(min_size: Vector2) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = min_size
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.10, 0.13, 1.0)
	sb.border_color = Color(0.45, 0.48, 0.56, 1.0)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	frame.add_theme_stylebox_override("panel", sb)
	return frame


func _make_bar(fill_color: Color, height: int) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, height)
	bar.show_percentage = false

	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.12, 0.12, 0.15)
	bg.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("background", bg)

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("fill", fill)
	return bar


func _make_bar_label() -> Label:
	var lbl := Label.new()
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	return lbl


func _refresh() -> void:
	var p := get_parent()
	if not p or not _level_label or not _weapon_hud_icon:
		return
	_level_label.text = "Lv.%d %s" % [p.level, p.job_name]

	var weapon: WeaponData = p._get_active_weapon()
	_weapon_hud_icon.texture = weapon.icon
	if weapon.is_ranged and weapon.ammo_type != "":
		_weapon_hud_label.text = "%s (%d)" % [weapon.weapon_name, p.get_ammo_count(weapon.ammo_type)]
	else:
		_weapon_hud_label.text = weapon.weapon_name

	_hp_bar.max_value = p.max_hp
	_hp_bar.value = p.current_hp
	_hp_text.text = "HP %d / %d" % [p.current_hp, p.max_hp]

	if _mp_bar and _mp_text:
		_mp_bar.max_value = p.max_mp
		_mp_bar.value = p.current_mp
		_mp_text.text = "MP %d / %d" % [p.current_mp, p.max_mp]

	_exp_bar.max_value = p.exp_to_next
	_exp_bar.value = p.current_exp
	var pct: float = (float(p.current_exp) / maxf(1.0, float(p.exp_to_next))) * 100.0
	_exp_text.text = "EXP %d / %d (%.1f%%)" % [p.current_exp, p.exp_to_next, pct]


# --- 5. MOVEABLE QUEST TRACKER WINDOW ---

func _build_worldmap_window() -> void:
	var win := _create_draggable_window("World Map — Sunshore & Victoria Island", Vector2(716, 486), Vector2(218, 56))
	_worldmap_window = win["panel"]
	var vbox: VBoxContainer = win["content"]
	vbox.add_theme_constant_override("separation", 6)

	_worldmap_canvas = Control.new()
	_worldmap_canvas.set_script(WORLD_MAP_CANVAS_SCRIPT)
	_worldmap_canvas.custom_minimum_size = Vector2(688, 344)
	vbox.add_child(_worldmap_canvas)

	var info_card := _make_card_panel()
	vbox.add_child(info_card)
	var info_v := VBoxContainer.new()
	info_v.add_theme_constant_override("separation", 4)
	info_card.add_child(info_v)

	_worldmap_info_lbl = Label.new()
	_worldmap_info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_worldmap_info_lbl.add_theme_font_size_override("font_size", 11)
	_worldmap_info_lbl.add_theme_color_override("font_color", Color(0.90, 0.94, 1.0))
	info_v.add_child(_worldmap_info_lbl)

	var route_row := HBoxContainer.new()
	route_row.add_theme_constant_override("separation", 8)
	info_v.add_child(route_row)

	_worldmap_route_lbl = Label.new()
	_worldmap_route_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_worldmap_route_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_worldmap_route_lbl.add_theme_font_size_override("font_size", 11)
	_worldmap_route_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	route_row.add_child(_worldmap_route_lbl)

	var clr_btn := Button.new()
	clr_btn.text = "Clear Route"
	clr_btn.focus_mode = Control.FOCUS_NONE
	clr_btn.pressed.connect(func():
		if _worldmap_canvas and _worldmap_canvas.has_method("clear_route"):
			_worldmap_canvas.clear_route()
	)
	route_row.add_child(clr_btn)

	_worldmap_canvas.zone_info_changed.connect(func(info_txt: String, route_txt: String):
		if _worldmap_info_lbl:
			_worldmap_info_lbl.text = info_txt
		if _worldmap_route_lbl:
			_worldmap_route_lbl.text = route_txt
	)
	_worldmap_canvas.setup(get_parent())
	_worldmap_window.visible = false


func _build_quest_window() -> void:
	var win := _create_draggable_window("Quest Tracker", Vector2(276, 170), Vector2(860, 56))
	_quest_window = win["panel"]
	var vbox: VBoxContainer = win["content"]

	_quest_list_box = VBoxContainer.new()
	_quest_list_box.add_theme_constant_override("separation", 6)
	vbox.add_child(_quest_list_box)

	# Keep Quest Tracker closed on log-in; players can open it anytime with Q or the Quests button!
	_quest_window.visible = false
	call_deferred("_position_quest_tracker")


func _position_quest_tracker() -> void:
	if not _quest_window:
		return
	var vp: Viewport = get_viewport()
	if vp:
		var vp_size: Vector2 = vp.get_visible_rect().size
		_quest_window.position = Vector2(maxf(12.0, vp_size.x - 292.0), 54.0)
	_refresh_quest_window()


func _on_quests_changed() -> void:
	_refresh_quest_window()
	if _dialogue_window and _dialogue_window.visible and _dlg_npc_id != "":
		_open_npc_dialogue(_dlg_npc_id)


func _refresh_quest_window() -> void:
	if not _quest_list_box:
		return
	for child in _quest_list_box.get_children():
		child.queue_free()

	var p := get_parent()
	if not p:
		return

	var active: Array = p.active_quests
	var completed: Array = p.completed_quests
	var progress: Dictionary = p.quest_progress

	if active.is_empty():
		var card := _make_card_panel()
		_quest_list_box.add_child(card)
		var hint := Label.new()
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.add_theme_font_size_override("font_size", 12)
		if completed.size() >= QuestData.QUEST_ORDER.size():
			hint.text = "All Sunshore Island tutorial quests complete! Explore Payon Ant Tunnel I or revisit the beach anytime."
			hint.add_theme_color_override("font_color", Color(0.55, 0.96, 0.62))
		elif not completed.has("q1_movement"):
			hint.text = "Walk to Lumi nearby on the West Beach and press Up (or click them) to start your Sunshore Island tutorial!"
			hint.add_theme_color_override("font_color", Color(1.0, 0.92, 0.52))
		elif not completed.has("q2_pip_lesson"):
			hint.text = "Walk east along the beach and talk to Pip [Up] (yellow cap) to learn HP, MP, Potions & First Aide!"
			hint.add_theme_color_override("font_color", Color(1.0, 0.92, 0.52))
		elif not completed.has("q3_gear_stats"):
			hint.text = "Head east onto Coral Boardwalk and talk to Garrick [Up] to learn clothes, gear, Blits & stats!"
			hint.add_theme_color_override("font_color", Color(1.0, 0.92, 0.52))
		elif not completed.has("q4_kori_snails") or not completed.has("q5_kori_crabs"):
			hint.text = "Head east to the Tidepool Shores and talk to Kori [Up] for Snail, Clam, Oyster & Crab combat training!"
			hint.add_theme_color_override("font_color", Color(1.0, 0.92, 0.52))
		else:
			hint.text = "Head to Suncrest Harbor Pier on the far east shore and talk to Capt. Brine [Up] to depart!"
			hint.add_theme_color_override("font_color", Color(1.0, 0.92, 0.52))
		card.add_child(hint)
		_quest_window.reset_size()
		return

	for qid in active:
		var q: Dictionary = QuestData.get_quest(str(qid))
		if q.is_empty():
			continue
		var card := _make_card_panel()
		_quest_list_box.add_child(card)

		var qbox := VBoxContainer.new()
		qbox.add_theme_constant_override("separation", 3)
		card.add_child(qbox)

		var is_done: bool = QuestData.is_quest_complete(str(qid), progress)
		var head := HBoxContainer.new()
		qbox.add_child(head)

		var title_lbl := Label.new()
		title_lbl.text = str(q["title"])
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.add_theme_font_size_override("font_size", 13)
		title_lbl.add_theme_color_override("font_color", Color(0.52, 0.98, 0.56) if is_done else Color(1.0, 0.90, 0.42))
		head.add_child(title_lbl)

		var exp_lbl := Label.new()
		exp_lbl.text = "+%d EXP" % int(q["exp_reward"])
		exp_lbl.add_theme_font_size_override("font_size", 11)
		exp_lbl.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0))
		head.add_child(exp_lbl)

		for obj in q.get("objectives", []):
			var key: String = str(obj["key"])
			var target: int = int(obj["target"])
			var cur: int = mini(target, int(progress.get(key, 0)))
			var obj_lbl := Label.new()
			obj_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			obj_lbl.text = "• %s (%d/%d)" % [str(obj["label"]), cur, target]
			obj_lbl.add_theme_font_size_override("font_size", 11)
			obj_lbl.add_theme_color_override("font_color", Color(0.60, 0.95, 0.64) if cur >= target else Color(0.86, 0.89, 0.95))
			qbox.add_child(obj_lbl)

		if is_done:
			var npc_info: Dictionary = QuestData.get_npc(str(q["npc_id"]))
			var turn_lbl := Label.new()
			turn_lbl.text = "Ready! Return to %s" % str(npc_info.get("name", "NPC"))
			turn_lbl.add_theme_font_size_override("font_size", 11)
			turn_lbl.add_theme_color_override("font_color", Color(0.45, 0.98, 0.62))
			qbox.add_child(turn_lbl)

	if _quest_window:
		_quest_window.reset_size()


# --- 6. CLASSIC MAPLESTORY MOVEABLE NPC DIALOGUE WINDOW ---

func _build_dialogue_window() -> void:
	var win := _create_draggable_window("NPC Conversation", Vector2(540, 260), Vector2(310, 170))
	_dialogue_window = win["panel"]
	var vbox: VBoxContainer = win["content"]

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 14)
	top_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(top_row)

	# Left NPC Portrait Frame
	var portrait_col := VBoxContainer.new()
	portrait_col.custom_minimum_size = Vector2(118, 0)
	portrait_col.add_theme_constant_override("separation", 4)
	top_row.add_child(portrait_col)

	var frame := _make_slot_frame(Vector2(110, 118))
	portrait_col.add_child(frame)

	_dlg_portrait = TextureRect.new()
	_dlg_portrait.custom_minimum_size = Vector2(96, 108)
	_dlg_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dlg_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_dlg_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.add_child(_dlg_portrait)

	_dlg_name_lbl = Label.new()
	_dlg_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dlg_name_lbl.add_theme_font_size_override("font_size", 13)
	_dlg_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.80))
	portrait_col.add_child(_dlg_name_lbl)

	_dlg_title_lbl = Label.new()
	_dlg_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dlg_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_title_lbl.add_theme_font_size_override("font_size", 10)
	_dlg_title_lbl.add_theme_color_override("font_color", Color(0.68, 0.82, 0.96))
	portrait_col.add_child(_dlg_title_lbl)

	# Right Speech Box
	var speech_card := _make_card_panel()
	speech_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speech_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_row.add_child(speech_card)

	var speech_box := VBoxContainer.new()
	speech_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	speech_card.add_child(speech_box)

	_dlg_body_lbl = Label.new()
	_dlg_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dlg_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_body_lbl.add_theme_font_size_override("font_size", 13)
	_dlg_body_lbl.add_theme_color_override("font_color", Color(0.93, 0.95, 0.99))
	speech_box.add_child(_dlg_body_lbl)

	_dlg_page_lbl = Label.new()
	_dlg_page_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_dlg_page_lbl.add_theme_font_size_override("font_size", 11)
	_dlg_page_lbl.add_theme_color_override("font_color", Color(0.62, 0.70, 0.82))
	speech_box.add_child(_dlg_page_lbl)

	# Footer Controls
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	vbox.add_child(btn_row)

	_dlg_guide_btn = Button.new()
	_dlg_guide_btn.text = "Read Guide"
	_dlg_guide_btn.focus_mode = Control.FOCUS_NONE
	_dlg_guide_btn.pressed.connect(_on_dialogue_read_guide_pressed)
	btn_row.add_child(_dlg_guide_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_row.add_child(spacer)

	_dlg_back_btn = Button.new()
	_dlg_back_btn.text = "< Back"
	_dlg_back_btn.focus_mode = Control.FOCUS_NONE
	_dlg_back_btn.pressed.connect(func():
		_dlg_page_idx = maxi(0, _dlg_page_idx - 1)
		_refresh_dialogue_page()
	)
	btn_row.add_child(_dlg_back_btn)

	_dlg_next_btn = Button.new()
	_dlg_next_btn.text = "Next >"
	_dlg_next_btn.focus_mode = Control.FOCUS_NONE
	_dlg_next_btn.pressed.connect(func():
		_dlg_page_idx = mini(_dlg_pages.size() - 1, _dlg_page_idx + 1)
		_refresh_dialogue_page()
	)
	btn_row.add_child(_dlg_next_btn)

	_dlg_action_btn = Button.new()
	_dlg_action_btn.text = "Accept Quest"
	_dlg_action_btn.focus_mode = Control.FOCUS_NONE
	_dlg_action_btn.pressed.connect(_on_dialogue_action_pressed)
	btn_row.add_child(_dlg_action_btn)

	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(func(): _dialogue_window.visible = false)
	btn_row.add_child(close_btn)


func _open_npc_dialogue(npc_id: String, force_guide: bool = false) -> void:
	var npc: Dictionary = QuestData.get_npc(npc_id)
	var p := get_parent()
	if npc.is_empty() or not p or not _dialogue_window:
		return

	_dlg_npc_id = npc_id
	_dlg_name_lbl.text = str(npc["name"])
	_dlg_title_lbl.text = "<%s>" % str(npc["title"])

	# Crop frame 0 of the 4-frame NPC sheet as a crisp portrait!
	var sheet_path: String = str(npc.get("sheet", ""))
	if sheet_path != "" and ResourceLoader.exists(sheet_path):
		var sheet := load(sheet_path) as Texture2D
		if sheet:
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(0, 0, int(sheet.get_width() / 4), int(sheet.get_height()))
			_dlg_portrait.texture = atlas

	var status: Dictionary = QuestData.get_npc_quest_status(
		npc_id,
		p.active_quests,
		p.completed_quests,
		p.quest_progress
	)
	var st: String = str(status.get("state", "none"))
	_dlg_quest_id = str(status.get("quest_id", ""))
	_dlg_pages.clear()

	if force_guide:
		_dlg_mode = "guide"
		for pg in npc.get("greeting", []):
			_dlg_pages.append(str(pg))
	elif st == "turnin":
		_dlg_mode = "turnin"
		var q: Dictionary = QuestData.get_quest(_dlg_quest_id)
		_dlg_pages.append(
			"[QUEST COMPLETE: %s]\n\n%s\n\nReward: +%d EXP" % [
				str(q["title"]),
				str(q["complete_text"]),
				int(q["exp_reward"]),
			]
		)
	elif st == "available":
		_dlg_mode = "offer"
		var q: Dictionary = QuestData.get_quest(_dlg_quest_id)
		for pg in npc.get("greeting", []):
			_dlg_pages.append(str(pg))
		_dlg_pages.append(
			"[NEW QUEST: %s]\n\n%s\n\nReward: +%d EXP" % [
				str(q["title"]),
				str(q["offer_text"]),
				int(q["exp_reward"]),
			]
		)
	elif st == "in_progress":
		_dlg_mode = "progress"
		var q: Dictionary = QuestData.get_quest(_dlg_quest_id)
		var lines: Array[String] = ["[IN PROGRESS: %s]\n%s\n" % [str(q["title"]), str(q["progress_text"])]]
		for obj in q.get("objectives", []):
			var key: String = str(obj["key"])
			var target: int = int(obj["target"])
			var cur: int = mini(target, int(p.quest_progress.get(key, 0)))
			lines.append("• %s: %d / %d" % [str(obj["label"]), cur, target])
		_dlg_pages.append("\n".join(lines))
	else:
		_dlg_mode = "done"
		var done_msg: String = str(npc.get("after_all_done", ""))
		if done_msg != "":
			_dlg_pages.append(done_msg)
		else:
			for pg in npc.get("greeting", []):
				_dlg_pages.append(str(pg))

	_dlg_page_idx = 0
	_refresh_dialogue_page()

	var vp: Viewport = get_viewport()
	if vp and not _dialogue_window.visible:
		var vp_sz: Vector2 = vp.get_visible_rect().size
		_dialogue_window.position = Vector2(
			maxf(16.0, (vp_sz.x - 540.0) * 0.5),
			maxf(64.0, (vp_sz.y - 320.0) * 0.5)
		)
	_dialogue_window.visible = true
	_dialogue_window.move_to_front()


func _refresh_dialogue_page() -> void:
	if _dlg_pages.is_empty():
		return
	_dlg_page_idx = clampi(_dlg_page_idx, 0, _dlg_pages.size() - 1)
	_dlg_body_lbl.text = _dlg_pages[_dlg_page_idx]
	_dlg_page_lbl.text = "Page %d / %d" % [_dlg_page_idx + 1, _dlg_pages.size()]

	var is_first: bool = (_dlg_page_idx == 0)
	var is_last: bool = (_dlg_page_idx == _dlg_pages.size() - 1)

	_dlg_back_btn.visible = _dlg_pages.size() > 1
	_dlg_back_btn.disabled = is_first
	_dlg_next_btn.visible = _dlg_pages.size() > 1 and not is_last
	_dlg_guide_btn.visible = (_dlg_mode in ["progress", "turnin", "done"])

	if _dlg_mode == "offer" and is_last:
		var q: Dictionary = QuestData.get_quest(_dlg_quest_id)
		_dlg_action_btn.visible = true
		_dlg_action_btn.text = "Accept Quest (+%d EXP)" % int(q.get("exp_reward", 0))
	elif _dlg_mode == "turnin":
		var q: Dictionary = QuestData.get_quest(_dlg_quest_id)
		_dlg_action_btn.visible = true
		_dlg_action_btn.text = "Complete Quest (+%d EXP)" % int(q.get("exp_reward", 0))
	else:
		_dlg_action_btn.visible = false


func _on_dialogue_read_guide_pressed() -> void:
	if _dlg_npc_id != "":
		_open_npc_dialogue(_dlg_npc_id, true)


func _on_dialogue_action_pressed() -> void:
	var p := get_parent()
	if not p or _dlg_quest_id == "":
		return
	if _dlg_mode == "offer":
		p.accept_quest(_dlg_quest_id)
		_dialogue_window.visible = false
	elif _dlg_mode == "turnin":
		p.complete_quest(_dlg_quest_id)
		_dialogue_window.visible = false


# --- 7. MOVEABLE NOVICE SKILLS WINDOW (K) ---

func _build_skills_window() -> void:
	var win := _create_draggable_window("Skills", Vector2(355, 455), Vector2(350, 68))
	_skills_window = win["panel"]
	var vbox: VBoxContainer = win["content"]

	var header_card := _make_card_panel()
	vbox.add_child(header_card)

	var hrow := HBoxContainer.new()
	header_card.add_child(hrow)

	_skills_job_lbl = Label.new()
	_skills_job_lbl.text = "Job: Novice"
	_skills_job_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skills_job_lbl.add_theme_font_size_override("font_size", 14)
	_skills_job_lbl.add_theme_color_override("font_color", Color(0.74, 0.92, 1.0))
	hrow.add_child(_skills_job_lbl)

	_skills_sp_lbl = Label.new()
	_skills_sp_lbl.text = "SP: 0"
	_skills_sp_lbl.add_theme_font_size_override("font_size", 14)
	_skills_sp_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
	hrow.add_child(_skills_sp_lbl)

	# 1. First Aid Skill Card
	var sk_card := _make_card_panel()
	vbox.add_child(sk_card)

	var sk_vbox := VBoxContainer.new()
	sk_vbox.add_theme_constant_override("separation", 6)
	sk_card.add_child(sk_vbox)

	var top_r := HBoxContainer.new()
	top_r.add_theme_constant_override("separation", 10)
	sk_vbox.add_child(top_r)

	var ic_frame := _make_slot_frame(Vector2(42, 42))
	top_r.add_child(ic_frame)

	var ic := TextureRect.new()
	ic.texture = ICON_FIRST_AID
	ic.custom_minimum_size = Vector2(32, 32)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ic_frame.add_child(ic)

	var info_col := VBoxContainer.new()
	info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_col.add_theme_constant_override("separation", 2)
	top_r.add_child(info_col)

	var name_lbl := Label.new()
	name_lbl.text = "First Aide"
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.add_theme_color_override("font_color", Color(0.58, 0.98, 0.66))
	info_col.add_child(name_lbl)

	_fa_lvl_lbl = Label.new()
	_fa_lvl_lbl.text = "Lv. 1 / 10  (1 HP per 1 MP)"
	_fa_lvl_lbl.add_theme_font_size_override("font_size", 11)
	_fa_lvl_lbl.add_theme_color_override("font_color", Color(0.95, 0.90, 0.56))
	info_col.add_child(_fa_lvl_lbl)

	_fa_plus_btn = Button.new()
	_fa_plus_btn.text = "+"
	_fa_plus_btn.custom_minimum_size = Vector2(30, 30)
	_fa_plus_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_fa_plus_btn.focus_mode = Control.FOCUS_NONE
	_fa_plus_btn.pressed.connect(func():
		var p := get_parent()
		if p and p.has_method("upgrade_first_aid"):
			p.upgrade_first_aid()
	)
	top_r.add_child(_fa_plus_btn)

	_fa_desc_lbl = Label.new()
	_fa_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fa_desc_lbl.add_theme_font_size_override("font_size", 11)
	_fa_desc_lbl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.94))
	sk_vbox.add_child(_fa_desc_lbl)

	_fa_cast_btn = Button.new()
	_fa_cast_btn.text = "Cast First Aide (1)"
	_fa_cast_btn.focus_mode = Control.FOCUS_NONE
	_fa_cast_btn.pressed.connect(func():
		var p := get_parent()
		if p and p.has_method("cast_first_aid"):
			p.cast_first_aid()
	)
	sk_vbox.add_child(_fa_cast_btn)

	# 2. Mana Convert Skill Card (Lv. 1..10 -> 15 HP to 5..50 MP!)
	var mc_card := _make_card_panel()
	vbox.add_child(mc_card)

	var mc_vbox := VBoxContainer.new()
	mc_vbox.add_theme_constant_override("separation", 6)
	mc_card.add_child(mc_vbox)

	var mc_top := HBoxContainer.new()
	mc_top.add_theme_constant_override("separation", 10)
	mc_vbox.add_child(mc_top)

	var mc_frame := _make_slot_frame(Vector2(42, 42))
	mc_top.add_child(mc_frame)

	var mc_ic := TextureRect.new()
	mc_ic.texture = ICON_MANA_CONVERT
	mc_ic.custom_minimum_size = Vector2(32, 32)
	mc_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mc_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mc_ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mc_frame.add_child(mc_ic)

	var mc_info := VBoxContainer.new()
	mc_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mc_info.add_theme_constant_override("separation", 2)
	mc_top.add_child(mc_info)

	var mc_name := Label.new()
	mc_name.text = "MP Aide"
	mc_name.add_theme_font_size_override("font_size", 14)
	mc_name.add_theme_color_override("font_color", Color(0.56, 0.86, 1.0))
	mc_info.add_child(mc_name)

	_mc_lvl_lbl = Label.new()
	_mc_lvl_lbl.text = "Lv. 1 / 10  (15 HP -> 5 MP)"
	_mc_lvl_lbl.add_theme_font_size_override("font_size", 11)
	_mc_lvl_lbl.add_theme_color_override("font_color", Color(0.95, 0.90, 0.56))
	mc_info.add_child(_mc_lvl_lbl)

	_mc_plus_btn = Button.new()
	_mc_plus_btn.text = "+"
	_mc_plus_btn.custom_minimum_size = Vector2(30, 30)
	_mc_plus_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_mc_plus_btn.focus_mode = Control.FOCUS_NONE
	_mc_plus_btn.pressed.connect(func():
		var p := get_parent()
		if p and p.has_method("upgrade_mana_convert"):
			p.upgrade_mana_convert()
	)
	mc_top.add_child(_mc_plus_btn)

	_mc_desc_lbl = Label.new()
	_mc_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mc_desc_lbl.add_theme_font_size_override("font_size", 11)
	_mc_desc_lbl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.94))
	mc_vbox.add_child(_mc_desc_lbl)

	_mc_cast_btn = Button.new()
	_mc_cast_btn.text = "Cast MP Aide (2)"
	_mc_cast_btn.focus_mode = Control.FOCUS_NONE
	_mc_cast_btn.pressed.connect(func():
		var p := get_parent()
		if p and p.has_method("cast_mana_convert"):
			p.cast_mana_convert()
	)
	mc_vbox.add_child(_mc_cast_btn)


func _refresh_skills_window() -> void:
	var p := get_parent()
	if not p or not _fa_lvl_lbl:
		return
	_skills_job_lbl.text = "Job: %s" % p.job_name
	_skills_sp_lbl.text = "SP: %d" % p.skill_points

	# First Aid (Lv. 1..10 -> 1:1 to 10:1 MP -> HP)
	var cur_lvl: int = p.first_aid_level
	var max_lvl: int = p.FIRST_AID_MAX_LEVEL
	var cur_rate: int = p.get_first_aid_hp_per_mp(cur_lvl)
	_fa_lvl_lbl.text = "Lv. %d / %d  (%d HP per 1 MP)" % [cur_lvl, max_lvl, cur_rate]
	var next_line: String = "MAX LEVEL! (10:1 MP-to-HP efficiency)"
	if cur_lvl < max_lvl:
		var next_rate: int = p.get_first_aid_hp_per_mp(cur_lvl + 1)
		next_line = "Next Lv.%d: %d HP per 1 MP (%d:1)" % [cur_lvl + 1, next_rate, next_rate]
	_fa_desc_lbl.text = "Converts up to %d MP into HP at a %d:1 ratio (up to +%d HP).\n%s" % [
		p.FIRST_AID_MP_PER_CAST,
		cur_rate,
		cur_rate * p.FIRST_AID_MP_PER_CAST,
		next_line
	]
	_fa_plus_btn.disabled = (p.skill_points <= 0 or cur_lvl >= max_lvl)
	_fa_cast_btn.text = "Cast First Aide (%s)" % KeybindManager.get_key_name("skill_first_aid")

	# Mana Convert (Lv. 1..10 -> 15 HP to 5..50 MP)
	if _mc_lvl_lbl:
		var mc_lvl: int = p.mana_convert_level
		var mc_max: int = p.MANA_CONVERT_MAX_LEVEL
		var mc_gain: int = p.get_mana_convert_mp_gain(mc_lvl)
		var hp_cost: int = p.MANA_CONVERT_HP_COST
		_mc_lvl_lbl.text = "Lv. %d / %d  (%d HP -> %d MP)" % [mc_lvl, mc_max, hp_cost, mc_gain]
		var mc_next: String = "MAX LEVEL! (15 HP -> 50 MP rate)"
		if mc_lvl < mc_max:
			var next_mp: int = p.get_mana_convert_mp_gain(mc_lvl + 1)
			mc_next = "Next Lv.%d: %d HP -> %d MP" % [mc_lvl + 1, hp_cost, next_mp]
		_mc_desc_lbl.text = "Converts %d HP into +%d MP (requires HP > %d).\n%s" % [hp_cost, mc_gain, hp_cost, mc_next]
		_mc_plus_btn.disabled = (p.skill_points <= 0 or mc_lvl >= mc_max)
		_mc_cast_btn.text = "Cast MP Aide (%s)" % KeybindManager.get_key_name("skill_mana_convert")


# --- 8. MOVEABLE DYNAMIC SUPPLY & DEMAND SHOP WINDOW (ALL VENDORS) ---

func _process(delta: float) -> void:
	if not _shop_window or not _shop_window.visible or not _shop_reset_lbl:
		return
	_shop_timer_accum += delta
	if _shop_timer_accum >= 0.5:
		_shop_timer_accum = 0.0
		var wm := _find_world_map()
		if wm and wm.has_method("get_vendor_economy"):
			var econ: ShopEconomy = wm.get_vendor_economy(_active_vendor_id)
			_shop_reset_lbl.text = "Dynamic Prices Reset in: %s (30-45m cycle)" % econ.get_reset_countdown_text()


func _build_shop_window() -> void:
	# Classic MapleStory Split-Pane Shop: Vendor Items + Buy-Back (LEFT) | Player Inventory Tabs (RIGHT)
	var win := _create_draggable_window("MapleStory Dynamic Shop", Vector2(900, 500), Vector2(140, 54))
	_shop_window = win["panel"]
	_shop_window.visibility_changed.connect(_on_shop_visibility_changed)
	var vbox: VBoxContainer = win["content"]

	# Top Vendor Header Banner (Portrait + Name + Reset Timer + Blits Balance + Leave Shop)
	var top_card := _make_card_panel()
	vbox.add_child(top_card)

	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 10)
	top_card.add_child(hrow)

	var p_frame := _make_slot_frame(Vector2(50, 56))
	hrow.add_child(p_frame)

	var m_port := TextureRect.new()
	m_port.custom_minimum_size = Vector2(40, 48)
	m_port.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	m_port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	m_port.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var m_atlas := AtlasTexture.new()
	m_atlas.atlas = TILLY_SHEET
	m_atlas.region = Rect2(0, 0, int(TILLY_SHEET.get_width() / 4), int(TILLY_SHEET.get_height()))
	m_port.texture = m_atlas
	p_frame.add_child(m_port)

	var intro_col := VBoxContainer.new()
	intro_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	intro_col.add_theme_constant_override("separation", 2)
	hrow.add_child(intro_col)

	_shop_vendor_lbl = Label.new()
	_shop_vendor_lbl.text = "Merchant Tilly — Dynamic Market"
	_shop_vendor_lbl.add_theme_font_size_override("font_size", 14)
	_shop_vendor_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
	intro_col.add_child(_shop_vendor_lbl)

	var m_sub := Label.new()
	m_sub.text = "Buy from the Vendor (Left) or Sell from your Inventory Tabs (Right). Buy-Back resets whenever you leave the shop!"
	m_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m_sub.add_theme_font_size_override("font_size", 11)
	m_sub.add_theme_color_override("font_color", Color(0.76, 0.84, 0.94))
	intro_col.add_child(m_sub)

	_shop_reset_lbl = Label.new()
	_shop_reset_lbl.text = "Dynamic Prices Reset in: 35:00 (30-45m cycle)"
	_shop_reset_lbl.add_theme_font_size_override("font_size", 11)
	_shop_reset_lbl.add_theme_color_override("font_color", Color(0.60, 0.94, 0.82))
	intro_col.add_child(_shop_reset_lbl)

	var right_hdr := VBoxContainer.new()
	right_hdr.add_theme_constant_override("separation", 4)
	right_hdr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hrow.add_child(right_hdr)

	var blit_box := HBoxContainer.new()
	blit_box.add_theme_constant_override("separation", 6)
	blit_box.alignment = BoxContainer.ALIGNMENT_END
	right_hdr.add_child(blit_box)

	var b_ic := TextureRect.new()
	b_ic.texture = ICON_BLIT
	b_ic.custom_minimum_size = Vector2(20, 20)
	b_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	b_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	b_ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	blit_box.add_child(b_ic)

	_shop_blits_lbl = Label.new()
	_shop_blits_lbl.text = "0 Blits"
	_shop_blits_lbl.add_theme_font_size_override("font_size", 15)
	_shop_blits_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	blit_box.add_child(_shop_blits_lbl)

	var leave_btn := Button.new()
	leave_btn.text = "Leave Shop"
	leave_btn.focus_mode = Control.FOCUS_NONE
	leave_btn.pressed.connect(func(): _shop_window.visible = false)
	right_hdr.add_child(leave_btn)

	# --- MAIN SPLIT-PANE BODY: LEFT = VENDOR | RIGHT = YOUR INVENTORY ---
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 10)
	vbox.add_child(split)

	# === LEFT PANE: VENDOR STOCK + SESSION BUY-BACK + DEMAND BOARD ===
	var left_panel := _make_card_panel()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(left_panel)

	var left_vbox := VBoxContainer.new()
	left_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vbox.add_theme_constant_override("separation", 6)
	left_panel.add_child(left_vbox)

	var left_title := Label.new()
	left_title.text = "VENDOR GOODS"
	left_title.add_theme_font_size_override("font_size", 12)
	left_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.48))
	left_vbox.add_child(left_title)

	var left_tabs := HBoxContainer.new()
	left_tabs.add_theme_constant_override("separation", 4)
	left_vbox.add_child(left_tabs)

	_shop_left_tab_btns.clear()
	for entry_t in [["shop", "Shop Items"], ["buyback", "Buy Back (0)"], ["demand", "Demand"]]:
		var tid: String = entry_t[0]
		var tbtn := Button.new()
		tbtn.text = entry_t[1]
		tbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tbtn.focus_mode = Control.FOCUS_NONE
		tbtn.pressed.connect(func():
			_shop_left_tab = tid
			_refresh_shop_window()
		)
		left_tabs.add_child(tbtn)
		_shop_left_tab_btns.append(tbtn)

	var left_scroll := ScrollContainer.new()
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_vbox.add_child(left_scroll)

	_shop_left_list = VBoxContainer.new()
	_shop_left_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_left_list.add_theme_constant_override("separation", 5)
	left_scroll.add_child(_shop_left_list)

	# === RIGHT PANE: PLAYER INVENTORY WITH EQUIP | USE | ETC TABS ===
	var right_panel := _make_card_panel()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(right_panel)

	var right_vbox := VBoxContainer.new()
	right_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vbox.add_theme_constant_override("separation", 6)
	right_panel.add_child(right_vbox)

	var right_title := Label.new()
	right_title.text = "YOUR INVENTORY (SELL TO VENDOR)"
	right_title.add_theme_font_size_override("font_size", 12)
	right_title.add_theme_color_override("font_color", Color(0.68, 0.92, 1.0))
	right_vbox.add_child(right_title)

	var right_tabs := HBoxContainer.new()
	right_tabs.add_theme_constant_override("separation", 4)
	right_vbox.add_child(right_tabs)

	_shop_right_tab_btns.clear()
	var inv_tab_names: Array[String] = ["Equip", "Use", "Etc"]
	for r_idx in range(inv_tab_names.size()):
		var rbtn := Button.new()
		rbtn.text = inv_tab_names[r_idx]
		rbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rbtn.focus_mode = Control.FOCUS_NONE
		rbtn.pressed.connect(func():
			_shop_right_tab = r_idx
			_refresh_shop_window()
		)
		right_tabs.add_child(rbtn)
		_shop_right_tab_btns.append(rbtn)

	var right_scroll := ScrollContainer.new()
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_vbox.add_child(right_scroll)

	_shop_right_list = VBoxContainer.new()
	_shop_right_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_right_list.add_theme_constant_override("separation", 5)
	right_scroll.add_child(_shop_right_list)


func _on_shop_visibility_changed() -> void:
	if _shop_window and not _shop_window.visible:
		# Reset session-only Buy-Back EVERY TIME the player closes/leaves the shop!
		var p := get_parent()
		if p and p.has_method("close_shop_session"):
			p.close_shop_session()
		_shop_left_tab = "shop"


func _open_shop_window(vendor_id: String = "tilly") -> void:
	if not _shop_window:
		return
	var new_vid: String = vendor_id if vendor_id != "" else "tilly"
	var p := get_parent()
	# Starting a fresh shop visit always begins with a clean empty Buy-Back list!
	if not _shop_window.visible or new_vid != _active_vendor_id:
		if p and p.has_method("close_shop_session"):
			p.close_shop_session()
		_shop_left_tab = "shop"
	_active_vendor_id = new_vid

	var vp: Viewport = get_viewport()
	if vp and not _shop_window.visible:
		var vp_sz: Vector2 = vp.get_visible_rect().size
		_shop_window.position = Vector2(
			maxf(12.0, (vp_sz.x - 900.0) * 0.5),
			maxf(48.0, (vp_sz.y - 540.0) * 0.5)
		)
	_shop_window.visible = true
	_shop_window.move_to_front()
	_refresh_shop_window()


func _on_market_updated() -> void:
	_refresh_shop_window()
	_refresh_inventory_window()


func _get_trend_color(pct: int, is_selling: bool) -> Color:
	if pct >= 5:
		return Color(0.46, 0.96, 0.58) if is_selling else Color(1.0, 0.58, 0.40)
	elif pct <= -5:
		return Color(1.0, 0.58, 0.40) if is_selling else Color(0.46, 0.96, 0.58)
	return Color(0.76, 0.82, 0.90)


func _refresh_shop_window() -> void:
	if not _shop_left_list or not _shop_right_list or not _shop_window:
		return
	var p := get_parent()
	var wm := _find_world_map()
	if not p:
		return
	if _shop_blits_lbl:
		_shop_blits_lbl.text = p.format_blits(p.blits)
	if not _shop_window.visible:
		return

	var econ: ShopEconomy = null
	if wm and wm.has_method("get_vendor_economy"):
		econ = wm.get_vendor_economy(_active_vendor_id)
	elif wm:
		econ = wm.get("shop_economy")
	if not econ:
		return

	if _shop_vendor_lbl:
		_shop_vendor_lbl.text = "%s — Dynamic Market" % econ.vendor_name
	if _shop_reset_lbl:
		_shop_reset_lbl.text = "Dynamic Prices Reset in: %s (30-45m cycle)" % econ.get_reset_countdown_text()

	# Count session Buy-Back entries for this vendor
	var bb_entries: Array = []
	for idx_bb in range(p.shop_buyback_entries.size()):
		var be: Dictionary = p.shop_buyback_entries[idx_bb]
		if str(be.get("vendor_id", "")) == _active_vendor_id:
			bb_entries.append({"idx": idx_bb, "data": be})

	# Highlight Left Tabs (Shop Items | Buy Back (N) | Demand)
	var left_ids: Array[String] = ["shop", "buyback", "demand"]
	if _shop_left_tab_btns.size() >= 3:
		_shop_left_tab_btns[0].text = "Shop Items"
		_shop_left_tab_btns[1].text = "Buy Back (%d)" % bb_entries.size()
		_shop_left_tab_btns[2].text = "Demand"
		for li in range(3):
			_shop_left_tab_btns[li].modulate = Color(1.18, 1.12, 0.82) if _shop_left_tab == left_ids[li] else Color(0.80, 0.83, 0.88)

	# Highlight Right Inventory Tabs (Equip | Use | Etc) with item counts
	var inv_names: Array[String] = ["Equip", "Use", "Etc"]
	for ri in range(_shop_right_tab_btns.size()):
		var cnt_tab: int = 0
		var ts: int = ri * 24
		for k in range(ts, mini(p.inventory.size(), ts + 24)):
			if p.inventory[k] != null:
				cnt_tab += 1
		_shop_right_tab_btns[ri].text = "%s (%d)" % [inv_names[ri], cnt_tab]
		_shop_right_tab_btns[ri].modulate = Color(1.18, 1.12, 0.82) if _shop_right_tab == ri else Color(0.80, 0.83, 0.88)

	# Clear both panes before rebuilding
	for child in _shop_left_list.get_children():
		child.queue_free()
	for child in _shop_right_list.get_children():
		child.queue_free()

	# =====================================================================
	# LEFT PANE RENDER: SHOP ITEMS / SESSION BUY-BACK / DEMAND BOARD
	# =====================================================================
	if _shop_left_tab == "shop":
		for item_id in ShopEconomy.BUY_ORDER:
			var entry: Dictionary = ShopEconomy.CATALOG[item_id]
			var unit_f: float = econ.get_dynamic_unit_price_float(item_id)
			var base_val: int = int(entry["intrinsic_value"])
			var max_q: int = int(entry.get("max_buy_qty", 999))
			var pct: int = econ.get_pct_delta(item_id)
			var trend_txt: String = econ.get_market_trend_label(item_id)
			var cur_stock: int = int(round(float(econ.stock.get(item_id, 0.0))))
			var init_qty: int = clampi(int(_shop_buy_qtys.get(item_id, 1)), 1, max_q)
			var init_total: int = econ.quote_buy_total(item_id, init_qty)

			var card := _make_card_panel()
			_shop_left_list.add_child(card)

			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			card.add_child(row)

			var res_path: String = str(entry["res_path"])
			var ic := TextureRect.new()
			ic.custom_minimum_size = Vector2(26, 26)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			if ResourceLoader.exists(res_path):
				var loaded := load(res_path)
				if loaded is ItemData:
					ic.texture = (loaded as ItemData).icon
				elif loaded is AmmoData:
					ic.texture = (loaded as AmmoData).icon
			row.add_child(ic)

			var col := VBoxContainer.new()
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.add_theme_constant_override("separation", 1)
			row.add_child(col)

			var nm := Label.new()
			nm.text = str(entry["name"])
			nm.add_theme_font_size_override("font_size", 12)
			col.add_child(nm)

			var sub := Label.new()
			sub.text = "Base %s | %.1f ea | Stk %d | %s" % [p.format_blits(base_val), unit_f, cur_stock, trend_txt]
			sub.add_theme_font_size_override("font_size", 10)
			sub.add_theme_color_override("font_color", _get_trend_color(pct, false))
			col.add_child(sub)

			var qty_spin := SpinBox.new()
			qty_spin.min_value = 1
			qty_spin.max_value = max_q
			qty_spin.step = 1
			qty_spin.rounded = true
			qty_spin.value = init_qty
			qty_spin.custom_minimum_size = Vector2(66, 26)
			row.add_child(qty_spin)

			var buy_btn := Button.new()
			buy_btn.text = "Buy (%s)" % p.format_blits(init_total)
			buy_btn.custom_minimum_size = Vector2(104, 28)
			buy_btn.disabled = (p.blits < init_total)
			buy_btn.focus_mode = Control.FOCUS_NONE
			row.add_child(buy_btn)

			qty_spin.value_changed.connect(func(v: float):
				var q: int = clampi(int(round(v)), 1, max_q)
				_shop_buy_qtys[item_id] = q
				var tot: int = econ.quote_buy_total(item_id, q)
				buy_btn.text = "Buy (%s)" % p.format_blits(tot)
				buy_btn.disabled = (p.blits < tot)
			)

			buy_btn.pressed.connect(func():
				var q: int = clampi(int(round(qty_spin.value)), 1, max_q)
				_shop_buy_qtys[item_id] = q
				if p.has_method("buy_from_shop"):
					p.buy_from_shop(_active_vendor_id, item_id, q)
			)

	elif _shop_left_tab == "buyback":
		if bb_entries.is_empty():
			var empty_bb := _make_card_panel()
			_shop_left_list.add_child(empty_bb)
			var elbl := Label.new()
			elbl.text = "No items to buy back.\nItems you sell during this visit appear here so you can undo an accidental sale — closing the shop permanently clears this list!"
			elbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			elbl.add_theme_font_size_override("font_size", 11)
			elbl.add_theme_color_override("font_color", Color(0.80, 0.85, 0.92))
			empty_bb.add_child(elbl)
		else:
			for bb_wrap in bb_entries:
				var bb_idx: int = int(bb_wrap["idx"])
				var be: Dictionary = bb_wrap["data"]
				var rpath: String = str(be.get("res_path", ""))
				var qty: int = int(be.get("qty", 1))
				var refund: int = int(be.get("price_paid", 0))
				var bname: String = str(be.get("name", "Item"))

				var card := _make_card_panel()
				_shop_left_list.add_child(card)

				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 6)
				card.add_child(row)

				var ic := TextureRect.new()
				ic.custom_minimum_size = Vector2(26, 26)
				ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				if rpath != "" and ResourceLoader.exists(rpath):
					var loaded := load(rpath)
					if loaded is WeaponData:
						ic.texture = (loaded as WeaponData).icon
					elif loaded is ShieldData:
						ic.texture = (loaded as ShieldData).icon
					elif loaded is ArmorData:
						ic.texture = (loaded as ArmorData).icon
					elif loaded is AmmoData:
						ic.texture = (loaded as AmmoData).icon
					elif loaded is ItemData:
						ic.texture = (loaded as ItemData).icon
				row.add_child(ic)

				var col := VBoxContainer.new()
				col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				col.add_theme_constant_override("separation", 1)
				row.add_child(col)

				var nm := Label.new()
				nm.text = ("%s (x%d)" % [bname, qty]) if qty > 1 else bname
				nm.add_theme_font_size_override("font_size", 12)
				nm.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
				col.add_child(nm)

				var sub := Label.new()
				sub.text = "Exact refund price: %s (clears on exit)" % p.format_blits(refund)
				sub.add_theme_font_size_override("font_size", 10)
				sub.add_theme_color_override("font_color", Color(0.68, 0.90, 0.80))
				col.add_child(sub)

				var bb_btn := Button.new()
				bb_btn.text = "Buy Back (%s)" % p.format_blits(refund)
				bb_btn.disabled = (p.blits < refund)
				bb_btn.focus_mode = Control.FOCUS_NONE
				bb_btn.pressed.connect(func():
					if p.has_method("buyback_from_shop"):
						p.buyback_from_shop(_active_vendor_id, bb_idx)
				)
				row.add_child(bb_btn)
	else:
		var board_hdr := Label.new()
		board_hdr.text = "Live Monster Loot Demand (±50% Swing, 30-45m Reset)"
		board_hdr.add_theme_font_size_override("font_size", 11)
		board_hdr.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
		_shop_left_list.add_child(board_hdr)

		for lid in ShopEconomy.LOOT_ORDER:
			var entry: Dictionary = ShopEconomy.CATALOG[lid]
			var buyback: int = econ.get_vendor_sell_price(lid)
			var base_val: int = int(entry["intrinsic_value"])
			var pct: int = econ.get_pct_delta(lid)
			var trend_txt: String = econ.get_market_trend_label(lid)
			var cur_stock: int = int(round(float(econ.stock.get(lid, 0.0))))

			var line := Label.new()
			line.text = "• %s: Base %s -> %s (%s, Stk %d)" % [
				str(entry["name"]),
				p.format_blits(base_val),
				p.format_blits(buyback),
				trend_txt,
				cur_stock
			]
			line.add_theme_font_size_override("font_size", 11)
			line.add_theme_color_override("font_color", _get_trend_color(pct, true))
			_shop_left_list.add_child(line)

	# =====================================================================
	# RIGHT PANE RENDER: PLAYER INVENTORY (EQUIP | USE | ETC) TO SELL!
	# =====================================================================
	var tab_start: int = _shop_right_tab * 24
	var tab_end: int = mini(p.inventory.size(), tab_start + 24)
	var found_right: bool = false

	for i in range(tab_start, tab_end):
		var slot = p.inventory[i]
		if not (slot is Dictionary) or not (slot.get("item") is Resource):
			continue
		var res: Resource = slot["item"]
		var cnt: int = int(slot.get("count", 0))
		if cnt <= 0:
			continue
		var item_id: String = econ.get_item_id_for_resource(res)
		if item_id == "":
			continue
		found_right = true

		var entry: Dictionary = ShopEconomy.CATALOG[item_id]
		var display_name: String = str(entry["name"])
		var base_val: int = int(entry["intrinsic_value"])
		var item_icon: Texture2D = null
		if res is WeaponData:
			item_icon = (res as WeaponData).icon
		elif res is ShieldData:
			item_icon = (res as ShieldData).icon
		elif res is ArmorData:
			item_icon = (res as ArmorData).icon
		elif res is AmmoData:
			item_icon = (res as AmmoData).icon
		elif res is ItemData:
			item_icon = (res as ItemData).icon

		var unit_price: int = econ.get_vendor_sell_price(item_id)
		var init_sq: int = clampi(int(_shop_sell_qtys.get(i, 1)), 1, cnt)
		var init_payout: int = econ.quote_sell_total(item_id, init_sq)
		var all_price: int = econ.quote_sell_total(item_id, cnt)
		var pct: int = econ.get_pct_delta(item_id)
		var trend_txt: String = econ.get_market_trend_label(item_id)

		var card := _make_card_panel()
		_shop_right_list.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		card.add_child(row)

		var ic := TextureRect.new()
		ic.texture = item_icon
		ic.custom_minimum_size = Vector2(26, 26)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		row.add_child(ic)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 1)
		row.add_child(col)

		var nm := Label.new()
		nm.text = ("%s (x%d)" % [display_name, cnt]) if cnt > 1 else display_name
		nm.add_theme_font_size_override("font_size", 12)
		col.add_child(nm)

		var sub := Label.new()
		sub.text = "Base %s | Now %s | %s" % [p.format_blits(base_val), p.format_blits(unit_price), trend_txt]
		sub.add_theme_font_size_override("font_size", 10)
		sub.add_theme_color_override("font_color", _get_trend_color(pct, true))
		col.add_child(sub)

		var sq_spin := SpinBox.new()
		sq_spin.min_value = 1
		sq_spin.max_value = cnt
		sq_spin.step = 1
		sq_spin.rounded = true
		sq_spin.value = init_sq
		sq_spin.custom_minimum_size = Vector2(62, 26)
		sq_spin.visible = (cnt > 1)
		row.add_child(sq_spin)

		var sell_btn := Button.new()
		sell_btn.text = ("Sell (+%s)" % p.format_blits(init_payout))
		sell_btn.focus_mode = Control.FOCUS_NONE
		row.add_child(sell_btn)

		sq_spin.value_changed.connect(func(v: float):
			var sq: int = clampi(int(round(v)), 1, cnt)
			_shop_sell_qtys[i] = sq
			var pay: int = econ.quote_sell_total(item_id, sq)
			sell_btn.text = "Sell (+%s)" % p.format_blits(pay)
		)

		sell_btn.pressed.connect(func():
			var sq: int = clampi(int(round(sq_spin.value)), 1, cnt) if cnt > 1 else 1
			if p.has_method("sell_to_shop"):
				p.sell_to_shop(_active_vendor_id, i, sq)
		)

		if cnt > 1:
			var sall_btn := Button.new()
			sall_btn.text = "All"
			sall_btn.tooltip_text = "Sell all %d for +%s" % [cnt, p.format_blits(all_price)]
			sall_btn.focus_mode = Control.FOCUS_NONE
			sall_btn.pressed.connect(func():
				if p.has_method("sell_to_shop"):
					p.sell_to_shop(_active_vendor_id, i, cnt)
			)
			row.add_child(sall_btn)

	if not found_right:
		var empty_card := _make_card_panel()
		_shop_right_list.add_child(empty_card)
		var elbl := Label.new()
		elbl.text = "No items in your %s tab.\nSwitch between Equip, Use, and Etc tabs above — or defeat Ants & Ant Eggs and press [Z] to loot drops!" % inv_names[_shop_right_tab]
		elbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		elbl.add_theme_font_size_override("font_size", 11)
		elbl.add_theme_color_override("font_color", Color(0.80, 0.85, 0.92))
		empty_card.add_child(elbl)
