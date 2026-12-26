extends Node
## Player preferences and input bindings, stored in user://settings.cfg.

signal changed

const PATH := "user://settings.cfg"
const ACTIONS := ["accel", "brake", "left", "right", "atk_l", "atk_r", "kick", "block", "special"]
const ACTION_NAMES := ["Accelerate", "Brake", "Steer left", "Steer right", "Strike left", "Strike right", "Kick", "Guard / dodge", "Special power"]
const DEFAULT_KEYS := {
	"p1": [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_Z, KEY_X, KEY_C, KEY_SHIFT, KEY_SPACE],
	"p2": [KEY_W, KEY_S, KEY_A, KEY_D, KEY_Q, KEY_E, KEY_R, KEY_F, KEY_G],
}
# Button, or [axis, direction] for sticks and triggers.
const DEFAULT_PAD := [
	[JOY_BUTTON_A, [JOY_AXIS_TRIGGER_RIGHT, 1.0]], [[JOY_AXIS_TRIGGER_LEFT, 1.0], JOY_BUTTON_DPAD_DOWN],
	[[JOY_AXIS_LEFT_X, -1.0], JOY_BUTTON_DPAD_LEFT], [[JOY_AXIS_LEFT_X, 1.0], JOY_BUTTON_DPAD_RIGHT],
	[JOY_BUTTON_LEFT_SHOULDER], [JOY_BUTTON_RIGHT_SHOULDER], [JOY_BUTTON_X], [JOY_BUTTON_B], [JOY_BUTTON_Y],
]

var values := {
	"fullscreen": false, "crt": false, "widescreen": false, "tall": false,
	"music": 8, "sfx": 9,
	"shake": true, "flashes": true, "game_speed": 100, "auto_throttle": false, "quick_recover": false,
	"difficulty": 1,
}
var keys := {"p1": [], "p2": []}
var pad := {"p1": [], "p2": []}
var persist := true        # tests turn this off


func _ready() -> void:
	reset_bindings()
	load_file()
	register_actions()


func reset_bindings() -> void:
	for p in ["p1", "p2"]:
		keys[p] = DEFAULT_KEYS[p].duplicate()
		pad[p] = [-1, -1, -1, -1, -1, -1, -1, -1, -1]    # -1: default pad layout


func get_value(key: String):
	return values[key]


func set_value(key: String, v) -> void:
	values[key] = v
	save_file()
	changed.emit()


func load_file() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	for k in values:
		values[k] = cfg.get_value("settings", k, values[k])
	for p in ["p1", "p2"]:
		var a: Array = cfg.get_value("keys", p, keys[p])
		if a.size() == ACTIONS.size():
			keys[p] = a
		var b: Array = cfg.get_value("pad", p, pad[p])
		if b.size() == ACTIONS.size():
			pad[p] = b


func save_file() -> void:
	if not persist:
		return
	var cfg := ConfigFile.new()
	for k in values:
		cfg.set_value("settings", k, values[k])
	for p in ["p1", "p2"]:
		cfg.set_value("keys", p, keys[p])
		cfg.set_value("pad", p, pad[p])
	cfg.save(PATH)


func register_actions() -> void:
	for index in 2:
		var p := "p%d" % (index + 1)
		for i in ACTIONS.size():
			var action := "%s_%s" % [p, ACTIONS[i]]
			if InputMap.has_action(action):
				InputMap.erase_action(action)
			InputMap.add_action(action, 0.35)
			var key := InputEventKey.new()
			key.physical_keycode = keys[p][i]
			InputMap.action_add_event(action, key)
			var binds: Array = DEFAULT_PAD[i] if pad[p][i] < 0 else [pad[p][i]]
			for b in binds:
				var ev: InputEvent
				if b is Array:
					ev = InputEventJoypadMotion.new()
					ev.axis = b[0]
					ev.axis_value = b[1]
				else:
					ev = InputEventJoypadButton.new()
					ev.button_index = b
				ev.device = index
				InputMap.action_add_event(action, ev)


func bind_key(player: String, index: int, code: int) -> void:
	# A key serves one action: swap with whoever had it.
	for p in ["p1", "p2"]:
		var at: int = keys[p].find(code)
		if at >= 0:
			keys[p][at] = keys[player][index]
	keys[player][index] = code
	register_actions()
	save_file()


func bind_pad(player: String, index: int, button: int) -> void:
	pad[player][index] = button
	register_actions()
	save_file()


func key_name(player: String, index: int) -> String:
	return OS.get_keycode_string(keys[player][index]).to_upper()


func pad_name(player: String, index: int) -> String:
	return "DEFAULT" if pad[player][index] < 0 else "BUTTON %d" % pad[player][index]
