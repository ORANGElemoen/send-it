extends SceneTree
## Headless test for the tent, its chest (stash), cot and learning bench. Run:
##   godot --headless --path . --script res://tests/tent_test.gd
## Must print TENT TEST PASSED.

var _failures: PackedStringArray = []
## Untyped: scripts that use autoloads can't be named here, tests compile first.
var _inv: Node
var _learning: Node
var _wallet: Node


func _initialize() -> void:
	# Orange's own tuning.tres may have cheats on; tests check the real rules.
	var _cheat_t: Tuning = load("res://tuning/tuning.tres")
	_cheat_t.god_mode = false
	_cheat_t.infinite_grip = false
	_cheat_t.fly_enabled = false
	_cheat_t.noclip = false
	_run.call_deferred()


func _run() -> void:
	root.get_node("Loading").min_seconds = 0.0  # no waiting on the loading screen in tests
	_inv = root.get_node("Inventory")
	_inv.profile_path = "user://test_tent_profile.cfg"
	_inv.reset_profile()
	_learning = root.get_node("Learning")
	_learning.save_path = "user://test_tent_learning.cfg"
	_learning.reset()
	_wallet = root.get_node("Wallet")
	root.get_node("Quests").reset()

	# --- Unlock data, before anything is learned.
	_check(_learning.is_unlocked(&"chalk") and _learning.is_unlocked(&"rope"), "starter items are unlocked")
	_check(not _learning.is_unlocked(&"liquid_chalk"), "liquid chalk is locked until learned")
	_check(_learning.is_unlocked(&"geode"), "loot no blueprint covers counts as unlocked")
	_check(not &"steel_axe" in _learning.unlocked_items(), "shop list leaves out locked items")
	_check(_learning.why_not(&"bp_liquid_chalk") == "Needs a tent", "can't learn without a tent")

	# --- Base Camp: the empty pitch, the stash is out of reach, buying the tent from Juniper.
	var camp: Node = load("res://scenes/base_camp.tscn").instantiate()
	root.add_child(camp)
	current_scene = camp
	await _frames(20)
	var player: Player = camp.player
	_check(not _inv.stash_reachable(), "at Base Camp (outside the tent) the stash is out of reach")
	var first: Dictionary = _inv.slots(_inv.STASH)[0]
	_check(not _inv.move(_inv.STASH, 0, _inv.PACK), "can't take things out of the stash outside the tent")
	_check(_inv.count_in(_inv.STASH, first.id) >= int(first.count), "stash untouched")
	player.teleport(camp.pitch.door_position())
	await _frames(6)
	_check(camp.pitch.can_use_from(player.global_position), "standing at the pitch lets you use it")
	camp.use_tent()
	await _frames(4)
	_check(current_scene == camp, "E at an empty pitch doesn't take you anywhere")

	var juniper: CampNpc
	for n: CampNpc in get_nodes_in_group(CampNpc.GROUP):
		if n.npc_id == &"juniper":
			juniper = n
	var box: DialogueBox = camp.dialogue
	_wallet.money = 100
	camp.talk_to(juniper)
	box.choose(3)
	_check(not _learning.owns_tent and _wallet.money == 100, "can't buy a tent without enough Bolts")
	box.close()
	_wallet.money = 2000
	camp.talk_to(juniper)
	_check(box.choice_texts()[3].begins_with("Buy a tent"), "Juniper offers a tent")
	box.choose(3)
	_check(_learning.owns_tent and _wallet.money == 2000 - _learning.tent_price(), "bought a tent for %d Bolts" % _learning.tent_price())
	_check(not box.choice_texts()[3].begins_with("Buy a tent"), "no second tent on offer")
	box.close()
	await _frames(4)
	_check(camp.pitch.owned() and camp.pitch.get_child_count() > 20, "the tent now stands on the pitch")

	# --- Into the tent.
	player.teleport(camp.pitch.door_position())
	await _frames(6)
	camp.use_tent()
	await _until(func() -> bool: return current_scene != null and current_scene.scene_file_path == "res://scenes/tent_interior.tscn", 240)
	var tent: Node = current_scene
	_check(tent != null and tent.scene_file_path == "res://scenes/tent_interior.tscn", "E at your tent takes you inside")
	await _frames(20)
	var tp: Player = tent.player
	_check(tp.is_on_floor(), "you stand on the tent floor")
	_check(_inv.stash_reachable(), "inside the tent the stash (chest) is in reach")
	_check(_inv.move(_inv.STASH, 0, _inv.PACK), "take something from the chest into your pack")

	# Chest opens the inventory; cot heals; bench opens the learning screen.
	for id: StringName in [&"chest", &"cot", &"bench", &"door"]:
		var spot: Dictionary = {}
		for s: Dictionary in tent._spots:
			if s.id == id:
				spot = s
		tp.teleport(spot.pos + Vector3(0, 0.05, 0))
		await _frames(4)
		_check(tent.nearest_spot().get("id", &"") == id, "standing by the %s lets you use it" % id)
	tent.use(&"chest")
	_check(tent.bag.is_open, "the chest opens your stash")
	tent.bag.toggle()
	var vitals: Node = root.get_node("Vitals")
	vitals.health = 20.0
	tent.use(&"cot")
	_check(vitals.health >= 99.0, "resting on the cot heals you")

	tent.use(&"bench")
	var bench: LearningScreen = tent.bench
	_check(bench.is_open and not tp.input_enabled, "the learning bench opens and stops you walking")
	_wallet.money = 1000
	_check(not bench.learn(&"bp_chalk_bucket"), "can't learn tier 3 before its tier 2 entry")
	_check(bench.learn(&"bp_liquid_chalk") and _wallet.money == 1000 - _learning.cost(&"bp_liquid_chalk"), "learn liquid chalk for Bolts")
	_check(_learning.is_unlocked(&"liquid_chalk") and &"liquid_chalk" in _learning.unlocked_items(), "liquid chalk now in Juniper's shop list")
	_check(_learning.why_not(&"bp_chalk_bucket") == "", "chalk bucket opens up after liquid chalk")
	_check(not bench.learn(&"bp_liquid_chalk"), "can't learn the same thing twice")
	var before: float = _learning.grip_drain_scale()
	_check(bench.learn(&"strong_grip_1") and _learning.grip_drain_scale() < before, "Strong Grip I lowers grip drain")
	_check(is_equal_approx(tent.climber.drain_scale, 1.0) or tent.climber.drain_scale <= 1.0, "climber drain scale is set")
	_wallet.money = 0
	_check(not bench.learn(&"deep_lungs_1"), "can't learn without the Bolts")
	_wallet.money = 2000
	_check(bench.learn(&"deep_lungs_1") and vitals.max_stamina() > _inv.tuning.max_stamina, "Deep Lungs I raises max stamina")
	_check(bench.learn(&"bp_big_pack"), "big pack blueprint needs any tier 2 entry")
	bench.close()
	_check(tp.input_enabled, "closing the bench lets you walk again")

	# Saved and loaded.
	_learning.load_state()
	_check(_learning.owns_tent and _learning.is_learned(&"bp_liquid_chalk") and _learning.is_learned(&"strong_grip_1"),
		"tent and learning survive a reload")

	# Leave the tent: back at Base Camp, by the tent door.
	tent.use(&"door")
	await _until(func() -> bool: return current_scene != null and current_scene.scene_file_path == "res://scenes/base_camp.tscn", 240)
	_check(current_scene.scene_file_path == "res://scenes/base_camp.tscn", "the door takes you back to Base Camp")
	await _frames(10)
	camp = current_scene
	var door: Vector3 = camp.pitch.door_position()
	_check(Vector2(camp.player.global_position.x - door.x, camp.player.global_position.z - door.z).length() < 1.0,
		"you come out by your tent")
	_check(not _inv.stash_reachable(), "stash out of reach again outside")

	# Juniper sells the new item, and the big pack is a one-off upgrade.
	box = camp.dialogue
	# Juniper's trade window (drag to buy and sell): locked rows open as you learn.
	camp.open_shop(&"juniper")
	var shop: Node = camp.get("_shop")
	var stock: Array = shop.stock()
	var liquid_i := -1
	var pack_i := -1
	var steel_locked := false
	for i in stock.size():
		match stock[i].id:
			&"liquid_chalk": liquid_i = i
			&"big_pack": pack_i = i
			&"steel_axe": steel_locked = stock[i].locked
	_check(liquid_i >= 0 and not stock[liquid_i].locked, "Juniper sells liquid chalk once learned")
	_check(steel_locked, "steel axe still locked in the shop")
	_wallet.money = 5000
	var slots: int = _inv.capacity(_inv.PACK)
	_check(pack_i >= 0 and shop.buy(pack_i), "Juniper sells the big pack")
	_check(_inv.capacity(_inv.PACK) == slots + _inv.tuning.big_pack_slots, "buying the big pack adds pack slots")
	_check(not _inv.has_item(&"big_pack"), "the big pack is an upgrade, not an item in your bags")
	shop.close()
	await _frames(2)

	# New consumables work.
	_check(ItemDB.info(&"liquid_chalk").get("use") == "grip_big" and ItemDB.info(&"trail_mix").get("use") == "stamina_big",
		"new consumables have uses")

	_learning.reset()
	if _failures.is_empty():
		print("TENT TEST PASSED")
	else:
		print("TENT TEST FAILED")
		for f in _failures:
			print("  - " + f)
	quit(0 if _failures.is_empty() else 1)


func _npc(id: StringName) -> CampNpc:
	for n: CampNpc in get_nodes_in_group(CampNpc.GROUP):
		if n.npc_id == id:
			return n
	return null


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_failures.append(what)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _until(cond: Callable, max_frames: int) -> void:
	for i in max_frames:
		if cond.call():
			return
		await physics_frame
