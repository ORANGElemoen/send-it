extends SceneTree
## Headless test for the day-night cycle:
##   godot --headless --path . --script res://tests/day_night_test.gd
## The clock runs, the sun sets and the moon rises, night lights (camp lanterns,
## rival headlamps) switch on after dark and off by day, and the clock is skipped.

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var inv: Node = root.get_node("Inventory")
	inv.profile_path = "user://test_daynight_profile.cfg"
	inv.reset_profile()
	DayNight.hour = -1.0
	var scene: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await _frames(20)
	var dn := scene.find_children("*", "DayNight", true, false)
	_check(not dn.is_empty(), "the canyon has a day-night cycle")
	var cycle: DayNight = dn[0]
	var sun: DirectionalLight3D = cycle.sun
	var tuning: Tuning = cycle.tuning
	_check(is_equal_approx(DayNight.hour, tuning.start_hour) or DayNight.hour > tuning.start_hour, "the game starts at the start hour")

	# The clock moves: one real minute is 24/day_length hours.
	var h0 := DayNight.hour
	await _frames(60)
	_check(DayNight.hour != h0, "the clock runs")

	# Noon: sun up, no night.
	tuning.day_cycle_enabled = false
	DayNight.hour = 12.0
	await _frames(15)
	_check(cycle.night < 0.05 and sun.light_energy > 0.3, "noon is bright (night %.2f, sun %.2f)" % [cycle.night, sun.light_energy])
	var lights := get_nodes_in_group(NightLight.GROUP)
	_check(lights.size() >= 8, "the map has night lights (%d)" % lights.size())
	var lit_noon := 0
	for l in lights:
		if (l as Light3D).visible and (l as Light3D).light_energy > 0.01:
			lit_noon += 1
	_check(lit_noon == 0, "no night light shines at noon (%d did)" % lit_noon)

	# Midnight: sun down, moon up, lights on.
	DayNight.hour = 0.0
	await _frames(15)
	_check(cycle.night > 0.95, "midnight is night (%.2f)" % cycle.night)
	_check(sun.light_energy < 0.02, "the sun is down at midnight")
	_check(cycle.moon.light_energy > 0.05, "the moon is up at midnight")
	var lit := 0
	for l in lights:
		if (l as Light3D).visible and (l as Light3D).light_energy > 0.01:
			lit += 1
	_check(lit >= 8, "night lights shine at midnight (%d)" % lit)
	_check(DayNight.is_night(), "is_night is true at midnight")

	# Dusk and dawn sit between.
	DayNight.hour = 18.0
	await _frames(5)
	_check(cycle.twilight > 0.8 and cycle.night > 0.05 and cycle.night < 0.95, "sunset is twilight (night %.2f)" % cycle.night)

	# T skips three hours.
	DayNight.hour = 9.0
	Input.action_press(&"time_skip")
	await _frames(2)
	Input.action_release(&"time_skip")
	await _frames(2)
	_check(absf(DayNight.hour - 12.0) < 0.2, "T skips 3 hours (now %.2f)" % DayNight.hour)

	# Fireflies exist and obey tuning.
	var flies := scene.find_children("*", "Fireflies", true, false)
	_check(not flies.is_empty(), "fireflies are in the world")

	# Full 24h sweep never produces NaN or negative energy.
	var ok := true
	for i in 48:
		DayNight.hour = i * 0.5
		await process_frame
		if sun.light_energy < 0.0 or is_nan(sun.light_energy) or is_nan(cycle.night):
			ok = false
	_check(ok, "a full day sweeps cleanly")

	inv.reset_profile()
	DayNight.hour = -1.0
	if _failures.is_empty():
		print("DAY NIGHT TEST PASSED")
	else:
		for f in _failures:
			print("FAIL: ", f)
		print("DAY NIGHT TEST FAILED")
	quit(0 if _failures.is_empty() else 1)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
	print(("ok   " if cond else "FAIL ") + msg)
