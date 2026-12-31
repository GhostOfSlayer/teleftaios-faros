class_name Keys
extends RefCounted
## The keyboard and the gamepad. The actions are made here and not in project.godot, so that an .exe
## already given out gets them with a downloaded update.
## Left stick or W A S D walk, arrows or the cross choose a mark, Enter or A goes to it, and at a rope
## left and right turn the light.

static var pad := false          # the last thing pressed was on a gamepad
static var told := false         # the keys have been shown once

const KEYS := {
	faros_left = [KEY_A], faros_right = [KEY_D], faros_up = [KEY_W], faros_down = [KEY_S],
	faros_next = [KEY_TAB], faros_use = [KEY_E], faros_help = [KEY_H], faros_menu = [], faros_slow = [KEY_SHIFT],
}
const BUTTONS := {
	faros_next = JOY_BUTTON_RIGHT_SHOULDER, faros_prev = JOY_BUTTON_LEFT_SHOULDER, faros_help = JOY_BUTTON_Y, faros_menu = JOY_BUTTON_START,
	ui_accept = JOY_BUTTON_A, ui_cancel = JOY_BUTTON_B,
	ui_left = JOY_BUTTON_DPAD_LEFT, ui_right = JOY_BUTTON_DPAD_RIGHT, ui_up = JOY_BUTTON_DPAD_UP, ui_down = JOY_BUTTON_DPAD_DOWN,
}
const STICK := {faros_left = [JOY_AXIS_LEFT_X, -1.0], faros_right = [JOY_AXIS_LEFT_X, 1.0], faros_up = [JOY_AXIS_LEFT_Y, -1.0], faros_down = [JOY_AXIS_LEFT_Y, 1.0]}

static func setup() -> void:
	if InputMap.has_action("faros_use"):
		return
	for a: String in KEYS.keys() + ["faros_prev"]:
		InputMap.add_action(a, 0.25)
		for k: int in KEYS.get(a, []):
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
	for a: String in BUTTONS:
		var e := InputEventJoypadButton.new()
		e.button_index = BUTTONS[a]
		e.device = -1
		if not InputMap.action_has_event(a, e): InputMap.action_add_event(a, e)
	for a: String in STICK:
		var e := InputEventJoypadMotion.new()
		e.axis = STICK[a][0]
		e.axis_value = STICK[a][1]
		e.device = -1
		InputMap.action_add_event(a, e)
