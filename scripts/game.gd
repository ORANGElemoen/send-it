extends Node
## Autoload "Game": input actions are registered here in code so they are easy
## to read and change in one place.

func _enter_tree() -> void:
	# WASD to move or climb, Shift sprint, Ctrl walk, Space jump or leap,
	# C crouch or let go of the wall.
	_keys("walk_left", [KEY_A, KEY_LEFT])
	_keys("walk_right", [KEY_D, KEY_RIGHT])
	_keys("move_forward", [KEY_W, KEY_UP])
	_keys("move_back", [KEY_S, KEY_DOWN])
	_keys("sprint", [KEY_SHIFT])
	_keys("walk_slow", [KEY_CTRL])
	_keys("jump", [KEY_SPACE])
	_keys("crouch", [KEY_C])
	_keys("restart", [KEY_R])
	# Base Camp: E talks to people, B rides back to camp after topping out.
	_keys("interact", [KEY_E])
	_keys("return_to_camp", [KEY_B])
	_keys("debug_panel", [KEY_F1, KEY_TAB])
	_keys("free_mouse", [KEY_ESCAPE])


func _keys(name: StringName, keys: Array) -> void:
	if InputMap.has_action(name):
		return
	InputMap.add_action(name)
	for key: int in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		InputMap.action_add_event(name, ev)
