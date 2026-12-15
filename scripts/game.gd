extends Node
## Autoload "Game": input actions are registered here in code so they are easy
## to read and change in one place.

## Holds sit on the wall plane z = 0; the climber hangs in front of it.
const WALL_Z := 0.0


func _enter_tree() -> void:
	_mouse("left_hand", MOUSE_BUTTON_LEFT)
	_mouse("right_hand", MOUSE_BUTTON_RIGHT)
	_keys("left_foot", [KEY_Q, KEY_SHIFT])
	_keys("right_foot", [KEY_E, KEY_SPACE])
	_keys("walk_left", [KEY_A, KEY_LEFT])
	_keys("walk_right", [KEY_D, KEY_RIGHT])
	# On the ground (third-person): WASD to move, Shift sprint, Ctrl walk,
	# Space jump, C crouch, F start or stop climbing.
	_keys("move_forward", [KEY_W, KEY_UP])
	_keys("move_back", [KEY_S, KEY_DOWN])
	_keys("sprint", [KEY_SHIFT])
	_keys("walk_slow", [KEY_CTRL])
	_keys("jump", [KEY_SPACE])
	_keys("crouch", [KEY_C])
	_keys("climb", [KEY_F])
	_keys("restart", [KEY_R])
	_keys("debug_panel", [KEY_F1, KEY_TAB])
	_keys("free_mouse", [KEY_ESCAPE])
	_keys("cycle_look", [KEY_F3])  # try the climber outfits


func _keys(name: StringName, keys: Array) -> void:
	if InputMap.has_action(name):
		return
	InputMap.add_action(name)
	for key: int in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		InputMap.action_add_event(name, ev)


func _mouse(name: StringName, button: MouseButton) -> void:
	if InputMap.has_action(name):
		return
	InputMap.add_action(name)
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(name, ev)
