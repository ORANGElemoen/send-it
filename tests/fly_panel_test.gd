extends SceneTree
## Headless test for fly / noclip and the tuning panel. Run from the project folder:
##   godot --headless --path . --script res://tests/fly_panel_test.gd
## Must print FLY PANEL TEST PASSED.

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var inv: Node = root.get_node("Inventory")
	inv.profile_path = "user://test_profile.cfg"
	root.get_node("MapData").set("path", "user://test_map.cfg")
	inv.reset_profile()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(40)
	var player: Player = main.get_node("Player")
	var climber: Climber = main.get_node("Climber")
	var panel: DebugPanel = main.get_node("DebugPanel")
	var t: Tuning = climber.tuning
	for bot: RivalBot in main.get_node("CombatWorld").bots:
		bot.set_physics_process(false)

	# Fly: two quick taps switch it on, gravity stops, a third pair switches it off.
	t.fly_enabled = true
	t.noclip = false
	await _frames(30)
	_check(player.is_on_floor(), "starts on the ground")
	_check(not player._fly_tap(), "one tap does nothing")
	_check(player._fly_tap() and player.flying, "second quick tap starts flying")
	player.velocity.y = 3.0
	await _frames(20)
	var y0 := player.global_position.y
	await _frames(60)
	_check(absf(player.global_position.y - y0) < 0.5, "no gravity while flying (%.2f)" % (player.global_position.y - y0))
	_check(player.collision_mask == 1, "collides with the world with noclip off")
	t.noclip = true
	await _frames(3)
	_check(player.collision_mask == 0, "noclip turns collision off while flying")
	t.noclip = false
	await _frames(3)
	_check(player._fly_tap() == false, "single tap while flying does nothing")
	_check(player._fly_tap() and not player.flying, "double tap lands")
	_check(player.collision_mask == 1, "collision is back after landing")
	t.fly_enabled = false
	player._fly_tap()
	_check(not player._fly_tap() and not player.flying, "fly_enabled off blocks flying")
	t.fly_enabled = true

	# Panel: sections, search, wheel safety, synced toggles.
	panel.visible = true
	await _frames(3)
	_check(panel._sections.size() >= 20, "panel has sections (%d)" % panel._sections.size())
	var sliders: Array[Node] = panel.find_children("*", "HSlider", true, false)
	_check(sliders.size() > 100, "sliders built (%d)" % sliders.size())
	var any_scrollable := false
	for s in sliders:
		any_scrollable = any_scrollable or (s as HSlider).scrollable
	_check(not any_scrollable, "no slider reacts to the mouse wheel")
	panel._search.text = "noclip"
	panel._apply_filter()
	var shown := 0
	for s: Dictionary in panel._sections:
		for r: Dictionary in s["rows"]:
			if (r["control"] as Control).visible:
				shown += 1
	_check(shown == 1, "searching noclip leaves one row (%d)" % shown)
	panel._search.text = "zzzz"
	panel._apply_filter()
	_check(panel._status.text.begins_with("Nothing"), "no match says so")
	panel._search.text = ""
	panel._apply_filter()
	var god := false
	panel._apply("god_mode", true)
	god = t.god_mode
	var boxes: Array[Node] = panel.find_children("*", "CheckBox", true, false)
	var on := 0
	for b in boxes:
		if (b as CheckBox).text == "God mode" or (b as CheckBox).text == "God Mode":
			on += int((b as CheckBox).button_pressed)
	_check(god and on == 2, "god mode box and the Debug row stay in step (%d on)" % on)
	panel._apply("god_mode", false)
	panel._apply("fly_enabled", false)
	panel._apply("max_grip", 50.0)
	_check(panel._changed_count() == 1, "one changed setting is counted (%d)" % panel._changed_count())

	# The panel and cheats work in every scene with a player, and cheats carry over.
	_check(DebugPanel.cheats_allowed(), "editor/debug runs allow cheats")
	panel._apply("god_mode", true)
	main.queue_free()
	await _frames(5)
	t.god_mode = false
	for path in ["res://scenes/base_camp.tscn", "res://scenes/tent_interior.tscn", "res://scenes/getting_started.tscn"]:
		var scene: Node = load(path).instantiate()
		root.add_child(scene)
		await _frames(30)
		var p2 := scene.get_node_or_null("DebugPanel") as DebugPanel
		_check(p2 != null, "%s has the tuning panel" % path.get_file())
		if p2 != null:
			_check(scene.get_node("Climber").tuning.god_mode, "god mode carried into %s" % path.get_file())
			var pl: Player = scene.get_node("Player")
			pl.tuning.fly_enabled = true
			pl.set_flying(true)
			await _frames(5)
			_check(p2._fly_label.visible, "FLYING label shows in %s" % path.get_file())
			pl.set_flying(false)
			pl.tuning.fly_enabled = false
			p2.visible = true
			await _frames(2)
			p2.visible = false
		scene.queue_free()
		await _frames(5)
		t.god_mode = false
	DebugPanel._cheats.clear()

	if _failures.is_empty():
		print("FLY PANEL TEST PASSED")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	if ok:
		print("ok   ", what)
	else:
		print("FAIL ", what)
		_failures.append(what)
