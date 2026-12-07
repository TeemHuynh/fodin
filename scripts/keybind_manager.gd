extends Node

const SAVE_PATH: String = "user://keybinds.cfg"

const DEFAULT_BINDS: Dictionary = {
	"move_left": KEY_LEFT,
	"move_right": KEY_RIGHT,
	"move_up": KEY_UP,
	"move_down": KEY_DOWN,
	"jump": KEY_ALT,
	"attack": KEY_CTRL,
	"toggle_equipment": KEY_E,
	"toggle_inventory": KEY_I,
	"toggle_stats": KEY_S,
}

const ACTION_LABELS: Dictionary = {
	"move_left": "Move Left",
	"move_right": "Move Right",
	"move_up": "Climb Up",
	"move_down": "Climb Down / Drop",
	"jump": "Jump",
	"attack": "Basic Attack",
	"toggle_equipment": "Equipment Window",
	"toggle_inventory": "Inventory Window",
	"toggle_stats": "Stats Window",
}


func _ready() -> void:
	_ensure_actions_exist()
	load_keybinds()


func _ensure_actions_exist() -> void:
	for action in DEFAULT_BINDS.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)


func set_keybind(action: String, keycode: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)

	InputMap.action_erase_events(action)
	var ev := InputEventKey.new()
	ev.keycode = keycode
	InputMap.action_add_event(action, ev)
	save_keybinds()


func get_key_name(action: String) -> String:
	var events := InputMap.action_get_events(action)
	for ev in events:
		if ev is InputEventKey:
			var code: Key = ev.keycode if ev.keycode != KEY_NONE else ev.physical_keycode
			return OS.get_keycode_string(code)
	return "Unbound"


func reset_to_defaults() -> void:
	for action in DEFAULT_BINDS.keys():
		set_keybind(action, DEFAULT_BINDS[action])


func save_keybinds() -> void:
	var config := ConfigFile.new()
	for action in DEFAULT_BINDS.keys():
		var events := InputMap.action_get_events(action)
		for ev in events:
			if ev is InputEventKey:
				config.set_value("keybinds", action, int(ev.keycode))
				break
	config.save(SAVE_PATH)


func load_keybinds() -> void:
	var config := ConfigFile.new()
	var err: Error = config.load(SAVE_PATH)
	if err != OK:
		reset_to_defaults()
		return

	for action in DEFAULT_BINDS.keys():
		var saved_key: int = config.get_value("keybinds", action, DEFAULT_BINDS[action])
		InputMap.action_erase_events(action)
		var ev := InputEventKey.new()
		ev.keycode = saved_key as Key
		InputMap.action_add_event(action, ev)
