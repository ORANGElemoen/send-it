extends Node
## Autoload "Game": sets up input actions in code so they're easy to read and
## change in one place, and works with keyboard and gamepad.

const PX_PER_METRE := 40.0


func _enter_tree() -> void:
	_action("climb_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0)
	_action("climb_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0)
	_action("climb_up", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP], JOY_AXIS_LEFT_Y, -1.0)
	_action("climb_down", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], JOY_AXIS_LEFT_Y, 1.0)
	## Space: dyno from a hold, jump from a ledge, and hold it in the air to catch.
	_action("dyno", [KEY_SPACE], [JOY_BUTTON_A])
	_action("let_go", [KEY_X, KEY_SHIFT], [JOY_BUTTON_B])
	_action("restart", [KEY_R], [JOY_BUTTON_START])
	_action("debug_panel", [KEY_F1, KEY_TAB], [JOY_BUTTON_BACK])


func _action(name: StringName, keys: Array, buttons: Array, axis: int = -1, axis_dir: float = 0.0) -> void:
	if InputMap.has_action(name):
		return
	InputMap.add_action(name, 0.35)
	for key: int in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		InputMap.action_add_event(name, ev)
	for button: int in buttons:
		var jb := InputEventJoypadButton.new()
		jb.button_index = button
		InputMap.action_add_event(name, jb)
	if axis >= 0:
		var jm := InputEventJoypadMotion.new()
		jm.axis = axis
		jm.axis_value = axis_dir
		InputMap.action_add_event(name, jm)
