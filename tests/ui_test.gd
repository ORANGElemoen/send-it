extends SceneTree
## Headless test for the pause menu and settings. Run from the project folder:
##   godot --headless --path . --script res://tests/ui_test.gd
## Must print UI TEST PASSED. Uses its own settings file, never the real one.

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var settings: Node = root.get_node("Settings")
	var menu: Node = root.get_node("PauseMenu")
	settings.save_path = "user://test_settings.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(settings.save_path))
	settings.load_settings()

	# Every action Game registers shows up, with a friendly name.
	var acts: Array[StringName] = settings.actions()
	_check(&"jump" in acts and &"free_mouse" in acts, "Game's actions are listed (%d)" % acts.size())
	_check(not acts.any(func(a: StringName) -> bool: return String(a).begins_with("ui_")), "Godot's ui_ actions are left out")
	_check(settings.action_label(&"free_mouse") == "Pause menu", "free_mouse is called Pause menu")
	var tuning_keys: Array[int] = []
	for ev in InputMap.action_get_events(&"debug_panel"):
		if ev is InputEventKey:
			tuning_keys.append((ev as InputEventKey).physical_keycode)
	_check(KEY_F1 in tuning_keys and KEY_QUOTELEFT in tuning_keys, "the tuning panel opens with F1 or ` (no Fn needed)")
	var restart_keys: Array[int] = []
	for ev in InputMap.action_get_events(&"restart"):
		if ev is InputEventKey:
			restart_keys.append((ev as InputEventKey).physical_keycode)
	_check(KEY_SLASH in restart_keys and not KEY_R in restart_keys, "a new run is / and R is free for reload")
	_check(settings.binding_text(&"jump") == "Space", "jump is Space (%s)" % settings.binding_text(&"jump"))

	# Rebinding: put jump on J, then on G (which takes G off throw rock).
	var j := InputEventKey.new()
	j.physical_keycode = KEY_J
	settings.bind(&"jump", 0, j)
	_check(_pressed_by(&"jump", KEY_J) and not _pressed_by(&"jump", KEY_SPACE), "jump rebinds to J")
	var g := InputEventKey.new()
	g.physical_keycode = KEY_G
	var taken: StringName = settings.bind(&"jump", 1, g)
	_check(taken == &"throw_rock", "binding G to jump takes it off throw rock (%s)" % taken)
	_check(not _pressed_by(&"throw_rock", KEY_G), "throw rock no longer on G")
	var rmb := InputEventMouseButton.new()
	rmb.button_index = MOUSE_BUTTON_MIDDLE
	rmb.pressed = true
	settings.bind(&"axe_swing", 0, rmb)
	_check(settings.binding_text(&"axe_swing").begins_with("Middle click"), "mouse buttons bind (%s)" % settings.binding_text(&"axe_swing"))

	# Options.
	settings.set_brightness(1.3)
	settings.set_mouse_sensitivity(2.0)
	settings.set_invert_y(true)
	settings.set_show_tips(false)
	_check(settings.look_scale() == Vector2(2.0, -2.0), "sensitivity and invert give the look scale (%s)" % settings.look_scale())

	# Saved and loaded back.
	settings.reset_controls_silently()
	settings.brightness = 1.0
	settings.show_tips = true
	settings.load_settings()
	_check(_pressed_by(&"jump", KEY_J) and _pressed_by(&"jump", KEY_G), "rebinds load back from disk")
	_check(not _pressed_by(&"throw_rock", KEY_G), "a taken key stays off after loading")
	_check(is_equal_approx(settings.brightness, 1.3) and not settings.show_tips, "brightness and tips load back")
	settings.reset_controls()
	_check(_pressed_by(&"jump", KEY_SPACE) and _pressed_by(&"throw_rock", KEY_G), "reset puts every key back")

	# Tips hide the HUD hint, in the real scene.
	var inv: Node = root.get_node("Inventory")
	inv.profile_path = "user://test_profile.cfg"
	inv.reset_profile()
	var camp: Node = load("res://scenes/base_camp.tscn").instantiate()
	root.add_child(camp)
	current_scene = camp
	await _frames(5)
	var tips := get_nodes_in_group(settings.TIPS_GROUP)
	_check(tips.size() >= 1, "the HUD hint is a tip (%d)" % tips.size())
	_check(tips.all(func(n: CanvasItem) -> bool: return n.self_modulate.a == 0.0), "tips off hides it")
	settings.set_show_tips(true)
	_check(tips.all(func(n: CanvasItem) -> bool: return n.self_modulate.a == 1.0), "tips on shows it")

	# Esc pauses, Esc again resumes.
	_press_esc()
	await _frames(2)
	_check(menu.is_open and paused, "Esc opens the pause menu and pauses")
	_check(not menu._camp_button.visible, "no ride back to camp when already in camp")
	menu.open_settings()
	_check(menu.settings_screen().visible, "Settings opens")
	_press_esc()
	await _frames(2)
	_check(menu.is_open and menu._main.visible, "Esc in Settings goes back to the menu")
	_press_esc()
	await _frames(2)
	_check(not menu.is_open and not paused, "Esc again resumes")

	# From the canyon: ride back to camp.
	change_scene_to_file("res://scenes/main.tscn")
	await _frames(20)
	inv.begin_expedition()
	menu.open()
	_check(menu._camp_button.visible, "the canyon offers a ride back to camp")
	root.get_node("Loading").min_seconds = 0.0
	menu.leave_to_camp()
	await _frames(20)
	while root.get_node("Loading").active:
		await _frames(5)
	_check(not paused and current_scene.scene_file_path == "res://scenes/base_camp.tscn", "ride back lands in Base Camp, unpaused")
	_check(not inv.in_expedition, "leaving early ends the expedition")

	settings.reset_options()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(settings.save_path))
	if _failures.is_empty():
		print("UI TEST PASSED")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		print("UI TEST FAILED (%d)" % _failures.size())
		quit(1)


func _pressed_by(action: StringName, key: Key) -> bool:
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.pressed = true
	return InputMap.event_is_action(ev, action, true)


func _press_esc() -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_ESCAPE
	ev.keycode = KEY_ESCAPE
	ev.pressed = true
	root.push_input(ev)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_failures.append(what)
