extends CanvasLayer

var _level_label: Label
var _hp_bar: ProgressBar
var _hp_text: Label
var _exp_bar: ProgressBar
var _exp_text: Label

var _keybind_panel: PanelContainer
var _action_buttons: Dictionary = {}
var _listening_action: String = ""


func _ready() -> void:
	var player := get_parent()
	if not player or not player.is_multiplayer_authority():
		queue_free()
		return

	_build_hud()
	_build_keybind_menu()
	player.stats_changed.connect(_refresh)
	_refresh()


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return

	# Capture the next key press when rebinding an action
	if _listening_action != "":
		get_viewport().set_input_as_handled()
		if event.keycode != KEY_ESCAPE:
			KeybindManager.set_keybind(_listening_action, event.keycode)
		_listening_action = ""
		_refresh_keybind_buttons()
		return

	# Toggle the keybind menu with Escape
	if event.keycode == KEY_ESCAPE:
		_toggle_keybind_menu()
		get_viewport().set_input_as_handled()


func _build_hud() -> void:
	# Top-right Controls button
	var keys_btn := Button.new()
	keys_btn.text = "Keys (Esc)"
	keys_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	keys_btn.offset_left = -105.0
	keys_btn.offset_top = 12.0
	keys_btn.offset_right = -12.0
	keys_btn.offset_bottom = 42.0
	keys_btn.focus_mode = Control.FOCUS_NONE
	keys_btn.pressed.connect(_toggle_keybind_menu)
	add_child(keys_btn)

	# Bottom HP/EXP bar panel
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
	top_row.add_theme_constant_override("separation", 16)
	vbox.add_child(top_row)

	_level_label = Label.new()
	_level_label.custom_minimum_size = Vector2(70, 0)
	_level_label.add_theme_font_size_override("font_size", 18)
	top_row.add_child(_level_label)

	_hp_bar = _make_bar(Color(0.82, 0.18, 0.2), 22)
	_hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(_hp_bar)

	_hp_text = _make_bar_label()
	_hp_bar.add_child(_hp_text)

	_exp_bar = _make_bar(Color(0.85, 0.72, 0.15), 16)
	vbox.add_child(_exp_bar)

	_exp_text = _make_bar_label()
	_exp_bar.add_child(_exp_text)


func _build_keybind_menu() -> void:
	_keybind_panel = PanelContainer.new()
	_keybind_panel.set_anchors_preset(Control.PRESET_CENTER)
	_keybind_panel.custom_minimum_size = Vector2(340, 290)
	_keybind_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_keybind_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_keybind_panel.visible = false
	add_child(_keybind_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	_keybind_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "Key Settings"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	vbox.add_child(title)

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
	_keybind_panel.visible = not _keybind_panel.visible
	_refresh_keybind_buttons()


func _start_rebind(action: String) -> void:
	_listening_action = action
	_refresh_keybind_buttons()


func _on_reset_pressed() -> void:
	_listening_action = ""
	KeybindManager.reset_to_defaults()
	_refresh_keybind_buttons()


func _refresh_keybind_buttons() -> void:
	for action in _action_buttons.keys():
		var btn: Button = _action_buttons[action]
		if action == _listening_action:
			btn.text = "Press any key..."
		else:
			btn.text = KeybindManager.get_key_name(action)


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
	_level_label.text = "Lv. %d" % p.level

	_hp_bar.max_value = p.max_hp
	_hp_bar.value = p.current_hp
	_hp_text.text = "HP %d / %d" % [p.current_hp, p.max_hp]

	_exp_bar.max_value = p.exp_to_next
	_exp_bar.value = p.current_exp
	var pct: float = (float(p.current_exp) / maxf(1.0, float(p.exp_to_next))) * 100.0
	_exp_text.text = "EXP %d / %d (%.1f%%)" % [p.current_exp, p.exp_to_next, pct]
