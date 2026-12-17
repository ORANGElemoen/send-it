extends SceneTree
## Chalk tiers add spare grip bars, trail mix adds bonus stamina. Run:
##   godot --headless --path . --script res://tests/boost_test.gd

var _failures: PackedStringArray = []


func _initialize() -> void:
	# Orange's own tuning.tres may have cheats on; tests check the real rules.
	var _cheat_t: Tuning = load("res://tuning/tuning.tres")
	_cheat_t.god_mode = false
	_cheat_t.infinite_grip = false
	_cheat_t.fly_enabled = false
	_cheat_t.noclip = false
	_run.call_deferred()


func _run() -> void:
	var inv: Node = root.get_node("Inventory")
	inv.profile_path = "user://test_profile.cfg"
	root.get_node("MapData").set("path", "user://test_map.cfg")
	inv.reset_profile()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(20)
	var c: Climber = main.get_node("Climber")
	var v: Node = root.get_node("Vitals")
	c.tuning.infinite_grip = false
	c.grip = 100.0
	c.grip_reserve = 0.0
	# Liquid chalk on a full bar still adds a spare bar.
	_check(v.apply_item("grip_big"), "liquid chalk works at full grip")
	_check(is_equal_approx(c.grip_reserve, 100.0), "liquid chalk = 2 bars (reserve %.0f)" % c.grip_reserve)
	_check(not v.apply_item("grip_big"), "a second liquid chalk does nothing while coated")
	_check(v.apply_item("grip_full"), "the bucket still helps on top")
	_check(is_equal_approx(c.grip_reserve, 300.0), "bucket = 4 bars (reserve %.0f)" % c.grip_reserve)
	# Spare grip pays first.
	c.drain_grip(120.0)
	_check(is_equal_approx(c.grip, 100.0) and is_equal_approx(c.grip_reserve, 180.0), "drain pays from the reserve first (%.0f / %.0f)" % [c.grip, c.grip_reserve])
	c.drain_grip(200.0)
	_check(is_equal_approx(c.grip_reserve, 0.0) and is_equal_approx(c.grip, 80.0), "then from the bar (%.0f / %.0f)" % [c.grip, c.grip_reserve])
	# Stamina bonus.
	v.stamina = v.max_stamina()
	v.stamina_bonus = 0.0
	_check(not v.apply_item("stamina"), "energy bar at full stamina does nothing")
	_check(v.apply_item("stamina_big"), "trail mix gives bonus even at full stamina")
	_check(is_equal_approx(v.stamina_bonus, 30.0), "bonus +30 (%.0f)" % v.stamina_bonus)
	v.spend_stamina(10.0)
	_check(is_equal_approx(v.stamina_bonus, 20.0) and is_equal_approx(v.stamina, v.max_stamina()), "bonus is spent first")
	v.apply_item("stamina_big")
	v.apply_item("stamina_big")
	_check(v.stamina_bonus <= v.tuning.bonus_stamina_max + 0.01, "bonus is capped (%.0f)" % v.stamina_bonus)
	# Summit ration: full refill, bonus, and a timed passive regen that works on the wall.
	v.stamina_bonus = 0.0
	v.stamina = 20.0
	_check(v.apply_item("stamina_ration"), "summit ration works")
	_check(is_equal_approx(v.stamina, v.max_stamina()) and is_equal_approx(v.stamina_bonus, 40.0), "ration refills + 40 bonus")
	_check(is_equal_approx(v.second_wind_left, 30.0), "and starts a 30 s second wind")
	v.stamina_bonus = 0.0
	v.stamina = 50.0
	await _frames(240)
	_check(v.stamina > 50.0 + 4.0 * 1.5, "second wind regrows stamina (%.1f)" % v.stamina)
	_check(v.second_wind_left < 29.0, "and counts down (%.1f)" % v.second_wind_left)
	v.reset()
	_check(v.second_wind_left == 0.0, "reset ends it")
	_check(v.stamina_bonus == 0.0 and c.grip_reserve == 0.0, "reset clears both")
	if _failures.is_empty():
		print("BOOST TEST PASSED")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_failures.append(what)
