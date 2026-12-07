extends CanvasLayer

var _level_label: Label
var _weapon_hud_icon: TextureRect
var _weapon_hud_label: Label
var _hp_bar: ProgressBar
var _hp_text: Label
var _exp_bar: ProgressBar
var _exp_text: Label

var _stats_btn: Button
var _equip_btn: Button
var _inv_btn: Button

# Independently moveable floating windows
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

var _stats_dmg_lbl: Label
var _stats_spd_lbl: Label
var _stats_box_lbl: Label
var _stats_def_lbl: Label

# Inventory window widgets
var _inv_slot_buttons: Array[Button] = []
var _inv_slot_icons: Array[TextureRect] = []
var _inv_slot_labels: Array[Label] = []
var _inv_slot_counts: Array[Label] = []
var _selected_inv_slot: int = -1
var _detail_name_lbl: Label
var _detail_desc_lbl: Label
var _detail_stats_lbl: Label
var _inv_equip_btn: Button


func _ready() -> void:
	var player := get_parent()
	if not player or not player.is_multiplayer_authority():
		queue_free()
		return

	_build_hud()
	_build_stats_window()
	_build_equipment_window()
	_build_inventory_window()
	_build_keybind_window()

	player.stats_changed.connect(_on_stats_changed)
	player.weapon_changed.connect(_on_gear_changed)
	player.shield_changed.connect(_on_gear_changed)
	player.inventory_changed.connect(_on_inventory_changed)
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

	if _listening_action != "":
		get_viewport().set_input_as_handled()
		if event.keycode != KEY_ESCAPE:
			KeybindManager.set_keybind(_listening_action, event.keycode)
		_listening_action = ""
		_refresh_keybind_buttons()
		_refresh_top_button_labels()
		return

	if event.is_action_pressed("toggle_stats"):
		_toggle_window(_stats_window)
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
	top_btns.offset_left = -430.0
	top_btns.offset_top = 12.0
	top_btns.offset_right = -12.0
	top_btns.offset_bottom = 42.0
	top_btns.alignment = BoxContainer.ALIGNMENT_END
	top_btns.add_theme_constant_override("separation", 8)
	add_child(top_btns)

	_stats_btn = Button.new()
	_stats_btn.text = "Stats (S)"
	_stats_btn.focus_mode = Control.FOCUS_NONE
	_stats_btn.pressed.connect(func(): _toggle_window(_stats_window))
	top_btns.add_child(_stats_btn)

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
	keys_btn.text = "Keys (Esc)"
	keys_btn.focus_mode = Control.FOCUS_NONE
	keys_btn.pressed.connect(_toggle_keybind_menu)
	top_btns.add_child(keys_btn)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_top = -66.0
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
	_level_label.custom_minimum_size = Vector2(64, 0)
	_level_label.add_theme_font_size_override("font_size", 18)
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
	_weapon_hud_label.custom_minimum_size = Vector2(160, 0)
	_weapon_hud_label.add_theme_font_size_override("font_size", 14)
	_weapon_hud_label.add_theme_color_override("font_color", Color(0.92, 0.94, 1.0))
	wep_box.add_child(_weapon_hud_label)

	_hp_bar = _make_bar(Color(0.82, 0.18, 0.2), 22)
	_hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(_hp_bar)

	_hp_text = _make_bar_label()
	_hp_bar.add_child(_hp_text)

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
	frame_sb.bg_color = Color(0.10, 0.11, 0.15, 0.96)
	frame_sb.border_color = Color(0.36, 0.42, 0.56, 1.0)
	frame_sb.set_border_width_all(2)
	frame_sb.set_corner_radius_all(6)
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
		_clamp_window_to_viewport(win)
		win.move_to_front()
		_refresh_all_windows()
	elif _drag_window == win:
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
	var win := _create_draggable_window("Equipment", Vector2(360, 425), Vector2(352, 64))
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

	# Future armor slots
	var gear_grid := GridContainer.new()
	gear_grid.columns = 2
	gear_grid.add_theme_constant_override("h_separation", 8)
	gear_grid.add_theme_constant_override("v_separation", 6)
	vbox.add_child(gear_grid)

	for slot_name in ["Head", "Body", "Legs", "Shoes"]:
		var slot_card := _make_card_panel()
		slot_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gear_grid.add_child(slot_card)

		var row := HBoxContainer.new()
		slot_card.add_child(row)

		var lbl := Label.new()
		lbl.text = slot_name
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 12)
		row.add_child(lbl)

		var empty_lbl := Label.new()
		empty_lbl.text = "Empty"
		empty_lbl.add_theme_font_size_override("font_size", 11)
		empty_lbl.add_theme_color_override("font_color", Color(0.55, 0.58, 0.65))
		row.add_child(empty_lbl)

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
	var win := _create_draggable_window("Inventory", Vector2(415, 445), Vector2(726, 64))
	_inv_window = win["panel"]
	var vbox: VBoxContainer = win["content"]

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

	for i in range(28):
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

	_inv_equip_btn = Button.new()
	_inv_equip_btn.text = "Equip"
	_inv_equip_btn.custom_minimum_size = Vector2(76, 34)
	_inv_equip_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_inv_equip_btn.focus_mode = Control.FOCUS_NONE
	_inv_equip_btn.pressed.connect(_on_inv_equip_pressed)
	detail_row.add_child(_inv_equip_btn)


# --- 4. MOVEABLE KEY SETTINGS WINDOW ---

func _build_keybind_window() -> void:
	var win := _create_draggable_window("Key Settings", Vector2(350, 390), Vector2(400, 100))
	_keybind_window = win["panel"]
	var vbox: VBoxContainer = win["content"]

	for action in KeybindManager.DEFAULT_BINDS.keys():
		var row := HBoxContainer.new()
		vbox.add_child(row)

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
	reset_btn.text = "Reset Defaults"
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

	_refresh_keybind_buttons()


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
	if _stats_btn:
		var k_stats: String = KeybindManager.get_key_name("toggle_stats")
		_stats_btn.text = ("Stats (%s) [+%d]" % [k_stats, ap]) if ap > 0 else ("Stats (%s)" % k_stats)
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


func _on_inv_slot_pressed(slot_idx: int) -> void:
	_selected_inv_slot = slot_idx
	_refresh_inventory_window()


func _on_inv_slot_gui_input(event: InputEvent, slot_idx: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.double_click:
		_selected_inv_slot = slot_idx
		_on_inv_equip_pressed()


func _on_inv_equip_pressed() -> void:
	var player := get_parent()
	if not player or _selected_inv_slot < 0 or _selected_inv_slot >= player.inventory.size():
		return
	var slot = player.inventory[_selected_inv_slot]
	if slot is Dictionary and slot.get("item") is AmmoData:
		if player.has_method("prioritize_ammo_slot") and player.prioritize_ammo_slot(_selected_inv_slot):
			_selected_inv_slot = -1
			_refresh_all_windows()
	elif player.has_method("equip_from_inventory"):
		if player.equip_from_inventory(_selected_inv_slot):
			_refresh_all_windows()


func _refresh_all_windows() -> void:
	_refresh_stats_window()
	_refresh_equipment_window()
	_refresh_inventory_window()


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

	var matk_total: int = p.get_total_magic_attack()
	var matk_str: String = ("  |  MATK: %d" % matk_total) if matk_total > 0 else ""
	_stats_dmg_lbl.text = "WATK: %d%s  |  Phys DMG: %d-%d%s" % [
		weapon.weapon_attack,
		matk_str,
		p.min_damage,
		p.max_damage,
		(" (Sw %.2fx/St %.2fx)" % [weapon.swing_damage_mult, weapon.stab_damage_mult]) if weapon.has_swing_and_stab else ""
	]
	_stats_spd_lbl.text = "Attack Speed: %.2f /s (%d ms)" % [aps, cd_ms]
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

	var inv: Array = p.inventory
	for i in range(_inv_slot_buttons.size()):
		var slot = inv[i] if i < inv.size() else null
		var btn: Button = _inv_slot_buttons[i]
		var icon_rect: TextureRect = _inv_slot_icons[i]
		var lbl: Label = _inv_slot_labels[i]
		var cnt_lbl: Label = _inv_slot_counts[i]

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
			elif item is AmmoData:
				icon_rect.texture = (item as AmmoData).icon
				lbl.text = (item as AmmoData).ammo_name
				cnt_lbl.text = "x%d" % cnt
			else:
				icon_rect.texture = null
				lbl.text = ""
				cnt_lbl.text = ""
		else:
			icon_rect.texture = null
			lbl.text = ""
			cnt_lbl.text = ""

		btn.modulate = Color(1.15, 1.12, 0.85) if i == _selected_inv_slot else Color.WHITE

	if _selected_inv_slot < 0 or _selected_inv_slot >= inv.size() or inv[_selected_inv_slot] == null:
		_selected_inv_slot = -1
		for i in range(inv.size()):
			if inv[i] != null:
				_selected_inv_slot = i
				_inv_slot_buttons[i].modulate = Color(1.15, 1.12, 0.85)
				break

	if _selected_inv_slot >= 0 and inv[_selected_inv_slot] is Dictionary:
		var sel_slot: Dictionary = inv[_selected_inv_slot]
		var item: Resource = sel_slot.get("item")
		var cnt: int = int(sel_slot.get("count", 1))
		if item is WeaponData:
			var w := item as WeaponData
			var cd_ms: int = w.get_effective_cooldown_ms()
			var aps: float = 1000.0 / float(maxi(1, cd_ms))
			_detail_name_lbl.text = "%s  [%s]" % [w.weapon_name, w.weapon_category]
			_detail_desc_lbl.text = w.description
			var atk_header: String = ("WATK %d | MATK %d" % [w.weapon_attack, w.magic_attack]) if w.magic_attack > 0 else ("WATK %d" % w.weapon_attack)
			if w.is_ranged:
				_detail_stats_lbl.text = "%s | DMG %d-%d | %.2f/s | Range %d%s" % [
					atk_header, w.min_damage, w.max_damage, aps, int(w.projectile_range),
					" | Ground Only" if not w.can_attack_in_air else ""
				]
			elif w.has_swing_and_stab:
				_detail_stats_lbl.text = "%s | DMG %d-%d | %.2f/s | Swing %.2fx / Stab %.2fx" % [
					atk_header, w.min_damage, w.max_damage, aps, w.swing_damage_mult, w.stab_damage_mult
				]
			else:
				_detail_stats_lbl.text = "%s | DMG %d-%d | %.2f/s | Reach %dx%d" % [
					atk_header, w.min_damage, w.max_damage, aps, int(w.attack_box_size.x), int(w.attack_box_size.y)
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
		elif item is AmmoData:
			var a := item as AmmoData
			var active_ammo: AmmoData = p.get_active_ammo(a.ammo_type)
			var is_first: bool = (active_ammo == a)
			_detail_name_lbl.text = "%s  (x%d)" % [a.ammo_name, cnt]
			_detail_desc_lbl.text = a.description
			_detail_stats_lbl.text = "Ammo ATK +%d  |  %s" % [
				a.bonus_damage,
				"Active (used first)" if is_first else "Click 'Use First' to prioritize"
			]
			_inv_equip_btn.text = "Active" if is_first else "Use First"
			_inv_equip_btn.disabled = is_first
	else:
		_detail_name_lbl.text = "Inventory"
		_detail_desc_lbl.text = "Select an item to inspect or double-click to equip."
		_detail_stats_lbl.text = ""
		_inv_equip_btn.text = "Equip"
		_inv_equip_btn.disabled = true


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
	_level_label.text = "Lv. %d" % p.level

	var weapon: WeaponData = p._get_active_weapon()
	_weapon_hud_icon.texture = weapon.icon
	if weapon.is_ranged and weapon.ammo_type != "":
		_weapon_hud_label.text = "%s (%d)" % [weapon.weapon_name, p.get_ammo_count(weapon.ammo_type)]
	else:
		_weapon_hud_label.text = weapon.weapon_name

	_hp_bar.max_value = p.max_hp
	_hp_bar.value = p.current_hp
	_hp_text.text = "HP %d / %d" % [p.current_hp, p.max_hp]

	_exp_bar.max_value = p.exp_to_next
	_exp_bar.value = p.current_exp
	var pct: float = (float(p.current_exp) / maxf(1.0, float(p.exp_to_next))) * 100.0
	_exp_text.text = "EXP %d / %d (%.1f%%)" % [p.current_exp, p.exp_to_next, pct]
