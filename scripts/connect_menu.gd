extends Control

var _ip_input: LineEdit
var _port_input: LineEdit
var _status_label: Label


func _ready() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(300, 220)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "MMORPG Server Connect"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	_ip_input = LineEdit.new()
	_ip_input.text = "127.0.0.1"
	_ip_input.placeholder_text = "Server IP"
	vbox.add_child(_ip_input)

	_port_input = LineEdit.new()
	_port_input.text = str(NetworkManager.DEFAULT_PORT)
	_port_input.placeholder_text = "Port"
	vbox.add_child(_port_input)

	var join_btn := Button.new()
	join_btn.text = "Connect as Client"
	join_btn.pressed.connect(_on_join_pressed)
	vbox.add_child(join_btn)

	var server_btn := Button.new()
	server_btn.text = "Start Dedicated Server"
	server_btn.pressed.connect(_on_server_pressed)
	vbox.add_child(server_btn)

	_status_label = Label.new()
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_status_label)


func _on_server_pressed() -> void:
	var port: int = int(_port_input.text)
	var err: Error = NetworkManager.start_server(port)
	if err != OK:
		_status_label.text = "Server failed: " + error_string(err)


func _on_join_pressed() -> void:
	var ip: String = _ip_input.text.strip_edges()
	var port: int = int(_port_input.text)
	_status_label.text = "Connecting..."
	var err: Error = NetworkManager.join_server(ip, port)
	if err != OK:
		_status_label.text = "Connect failed: " + error_string(err)
