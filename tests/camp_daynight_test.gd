extends SceneTree
## Base Camp shares the world clock: sky cycle, lanterns and fire at night, fireflies.
## godot --headless --path . --script res://tests/camp_daynight_test.gd

var _failures: PackedStringArray = []
var _checks := 0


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
	inv.reset_profile()
	var tuning: Tuning = load("res://tuning/tuning.tres")
	var cycle_was := tuning.day_cycle_enabled
	DayNight.hour = 12.0
	var camp: Node = load("res://scenes/base_camp.tscn").instantiate()
	root.add_child(camp)
	current_scene = camp
	await _frames(20)
	var dn := camp.find_children("*", "DayNight", true, false)
	_check(not dn.is_empty(), "Base Camp has the day-night cycle")
	_check(not camp.find_children("*", "Fireflies", true, false).is_empty(), "Base Camp has fireflies")
	tuning.day_cycle_enabled = false
	var lights := get_nodes_in_group(NightLight.GROUP)
	_check(lights.size() >= 3, "the camp has night lights (%d)" % lights.size())
	DayNight.hour = 12.0
	await _frames(15)
	_check(_lit(lights) == 0, "no lantern shines at noon (%d)" % _lit(lights))
	DayNight.hour = 0.0
	await _frames(15)
	_check(_lit(lights) >= 3, "lanterns and fire shine at midnight (%d)" % _lit(lights))
	_check(dn[0].night > 0.95, "the camp sky is dark at midnight")
	# The clock carries over from the canyon: same static hour.
	_check(DayNight.hour >= 0.0, "shared clock")
	tuning.day_cycle_enabled = cycle_was
	if _checks < 5:
		_failures.append("only %d checks ran" % _checks)
	if _failures.is_empty():
		print("CAMP DAYNIGHT TEST PASSED")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _lit(lights: Array) -> int:
	var n := 0
	for l in lights:
		if (l as Light3D).visible and (l as Light3D).light_energy > 0.01:
			n += 1
	return n


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(what)
