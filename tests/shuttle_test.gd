extends SceneTree
## Headless test for the Canyon Shuttle road tunnels. Run from the project folder:
##   godot --headless --path . --script res://tests/shuttle_test.gd

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.get_node("Inventory").set("profile_path", "user://test_profile.cfg")
	root.get_node("Inventory").call("reset_profile")
	var scene: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 5:
		await process_frame
	var wallet: Node = root.get_node("Wallet")
	var inv: Node = root.get_node("Inventory")
	var terrain: Node = scene.get_node("Terrain")
	_check(terrain.shuttles.size() == 4, "four road tunnels (%d)" % terrain.shuttles.size())
	for t in terrain.shuttles:
		print("  tunnel ", t.name, " at ", t.global_position, " facing ", -t.global_basis.z)
		_check(t.driver != null, "%s has a driver" % t.name)
	if terrain.shuttles.is_empty() or terrain.shuttles[0].driver == null:
		_finish()
		return
	# The truck, driver and road sit on the ground, and the road ramp has no cliff in it.
	for t in terrain.shuttles:
		var truck: Node3D = t.get_node("Shuttle")
		var gy: float = terrain.height_at(truck.global_position.x, truck.global_position.z)
		_check(absf(truck.global_position.y - gy) < 0.15, "%s: truck wheels on the ground (%.2f off)" % [t.name, truck.global_position.y - gy])
		var dr: Node3D = t.driver
		gy = terrain.height_at(dr.global_position.x, dr.global_position.z)
		_check(absf(dr.global_position.y - gy) < 0.15, "%s: driver on the ground" % t.name)
		var worst := 0.0
		var w0: Vector3 = t.to_global(Vector3(0, 0, 2.0))
		var last: float = terrain.height_at(w0.x, w0.z)
		for k in range(2, 38):
			var w: Vector3 = t.to_global(Vector3(0, 0, k * 2.0))
			var h: float = terrain.height_at(w.x, w.z)
			worst = maxf(worst, absf(h - last) / 2.0)
			last = h
		_check(worst < 0.45, "%s: road ramp is walkable (steepest %.2f)" % [t.name, worst])
		var road: Node = t.get_node_or_null("Road")
		_check(road != null, "%s has a road" % t.name)
	var d: Node = terrain.shuttles[0].driver
	_check(d.is_in_group(&"interactables"), "the driver can be talked to")
	_check(d.fare() == 120, "default fare is 120 Bolts")
	var inv0: Node = d.get_node(^"/root/Inventory")
	inv0.call(&"add_item", &"geode", 1)
	var tn := preload("res://tuning/tuning.tres") as Tuning
	var want: int = maxi(tn.shuttle_fare, roundi(ItemDB.value(&"geode") * tn.shuttle_fare_share / 10.0) * 10)
	_check(d.fare() == want, "a richer pack pays the share (%d)" % d.fare())
	inv0.call(&"remove_item", &"geode", 1)
	_check(d.fare() == 120, "fare falls back to the flat fare")

	# Talking: E opens the same talk window as Juniper, with the ride as a choice.
	d.interact_tap(scene.get_node("Player"), null)
	var box: DialogueBox = d.get_node("DriverTalk")
	_check(box.is_open(), "E opens the talk window")
	var texts := box.choice_texts()
	_check(texts.size() == 4 and texts[0].begins_with("Ride to Base Camp") and texts[3] == "See you.",
		"talk choices: ride, what is this place, how do I extract, see you (%s)" % str(texts))
	box.choose(2)
	_check(box.current_text().contains("extraction tower"), "'How do I extract?' explains the tower")
	box.choose(0)
	wallet.money = 5
	box.choose(0)
	_check(box.is_open() and box.last_result().contains("short") and wallet.money == 5,
		"ride with too few Bolts keeps the window open and costs nothing (%s)" % box.last_result())
	box.choose(3)
	_check(not box.is_open(), "See you closes the window")

	# Paying: pack Bolts go first, then the wallet. Too poor changes nothing.
	wallet.money = 100
	_check(not d.pay(), "100 Bolts can't cover 120")
	_check(wallet.money == 100, "a refused fare costs nothing")
	wallet.money = 200
	_check(d.pay() and wallet.money == 80, "the fare comes out of the wallet (%d left)" % wallet.money)
	inv.add_to(0, &"bolts", 50)  # 0 = PACK
	wallet.money = 100
	_check(d.pay(), "pack Bolts plus wallet cover the fare")
	_check(inv.count_in(0, &"bolts") == 0 and wallet.money == 30,
		"pack Bolts are spent first (wallet %d)" % wallet.money)
	_finish()


func _finish() -> void:
	if _failures.is_empty():
		print("SHUTTLE TEST PASSED")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
		printerr("  x ", what)
	else:
		print("  ok ", what)
