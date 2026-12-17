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
	_keys("place_piton", [KEY_X])
	_keys("restart", [KEY_SLASH])
	# Base Camp: E talks to people, B rides back to camp after topping out.
	_keys("interact", [KEY_E])
	_keys("return_to_camp", [KEY_B])
	# Getting Started: hold Enter to skip the whole tutorial, N to skip one step.
	_keys("skip_tutorial", [KEY_ENTER, KEY_KP_ENTER])
	_keys("tutorial_next", [KEY_N])
	_keys("debug_panel", [KEY_F1, KEY_QUOTELEFT, KEY_TAB])  # ` works without holding Fn on laptops
	_keys("free_mouse", [KEY_ESCAPE])
	_keys("cycle_look", [KEY_F3])  # try the climber outfits
	_keys("cycle_shader_look", [KEY_F4])  # try the shader looks (Look autoload)
	# Weapons: left click uses what's in your hand (axe swing, flare shot),
	# right click aims the flare pistol, F throws a rock, V swings the axe.
	_keys("attack", [])
	_mouse("attack", MOUSE_BUTTON_LEFT)
	_keys("aim", [])
	_mouse("aim", MOUSE_BUTTON_RIGHT)
	_keys("throw_rock", [KEY_F, KEY_G])
	_keys("reload", [KEY_R])  # restart moved to / so R can reload
	_keys("axe_swing", [KEY_V])
	_keys("holster", [KEY_Z])  # put everything away: empty hands
	# Inventory and quick-use (scripts/systems/).
	_keys("inventory", [KEY_I])
	_keys("world_map", [KEY_M])
	# Quest tracker: Caps Lock minimises or expands it; K picks a quest, hold Backspace to abandon.
	_keys("quest_toggle", [KEY_CAPSLOCK])
	_keys("quest_next", [KEY_K])
	_keys("quest_abandon", [KEY_BACKSPACE])
	_keys("quick_chalk", [KEY_Q])
	_keys("quick_heal", [KEY_H])
	_keys("headlamp", [KEY_L])
	_keys("time_skip", [KEY_T])  # test: jump the clock forward 3 hours
	# Hotbar: 1-5 pick a belt slot, the mouse wheel cycles weapons and tools.
	for i in 5:
		_keys(StringName("hotbar_%d" % (i + 1)), [KEY_1 + i])
	_mouse("hotbar_next", MOUSE_BUTTON_WHEEL_DOWN)
	_mouse("hotbar_prev", MOUSE_BUTTON_WHEEL_UP)


func _keys(name: StringName, keys: Array) -> void:
	if InputMap.has_action(name):
		return
	InputMap.add_action(name)
	for key: int in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		InputMap.action_add_event(name, ev)


## Adds a mouse button to an action made by _keys.
func _mouse(name: StringName, button: MouseButton) -> void:
	if not InputMap.has_action(name):
		InputMap.add_action(name)
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	if not InputMap.action_has_event(name, ev):
		InputMap.action_add_event(name, ev)
