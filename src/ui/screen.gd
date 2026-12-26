class_name Screen
extends Node2D
## Base for every screen. `app` is the Main node.

var app
var t := 0.0


func width() -> float:
	return get_viewport_rect().size.x


func height() -> float:
	return get_viewport_rect().size.y


## Left edge that centres a 320-pixel layout on wider screens.
func margin() -> float:
	return floorf((width() - 320.0) / 2.0)


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


## Menu input from either keyboard player or any pad.
static func pressed(event: InputEvent, what: String) -> bool:
	if not event.is_pressed() or event.is_echo() and what in ["ok", "back", "pause"]:
		return false
	match what:
		"up":
			return event.is_action("ui_up", true) or event.is_action("p2_accel", true)
		"down":
			return event.is_action("ui_down", true) or event.is_action("p2_brake", true)
		"left":
			return event.is_action("ui_left", true) or event.is_action("p2_left", true)
		"right":
			return event.is_action("ui_right", true) or event.is_action("p2_right", true)
		"ok":
			return event.is_action("ui_accept", true) or (event is InputEventKey and event.physical_keycode == KEY_Z) \
				or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_A)
		"back":
			return event.is_action("ui_cancel", true) or (event is InputEventKey and event.physical_keycode in [KEY_X, KEY_BACKSPACE]) \
				or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_B)
		"pause":
			return (event is InputEventKey and event.physical_keycode in [KEY_ESCAPE, KEY_ENTER, KEY_P]) \
				or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START)
	return false
