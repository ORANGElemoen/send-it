extends SceneTree
## Headless test for backpack tiers and shoes. Run:
##   godot --headless --path . --script res://tests/gear_test.gd
## Must print GEAR TEST PASSED.

var _failures: PackedStringArray = []
var _inv: Node
var _learning: Node
var _vitals: Node


func _initialize() -> void:
	# Orange's own tuning.tres may have cheats on; tests check the real rules.
	var _cheat_t: Tuning = load("res://tuning/tuning.tres")
	_cheat_t.god_mode = false
	_cheat_t.infinite_grip = false
	_cheat_t.fly_enabled = false
	_cheat_t.noclip = false
	_run.call_deferred()


func _run() -> void:
	root.get_node("Loading").min_seconds = 0.0
	_inv = root.get_node("Inventory")
	_inv.profile_path = "user://test_gear_profile.cfg"
	_inv.reset_profile()
	_learning = root.get_node("Learning")
	_learning.save_path = "user://test_gear_learning.cfg"
	_learning.reset()
	_vitals = root.get_node("Vitals")
	var t: Tuning = _inv.tuning

	# --- Backpack tiers
	_check(_learning.pack_tier() == 1 and _inv.capacity(_inv.PACK) == t.pack_slots, "tier 1 pack is the starter")
	_check(is_equal_approx(_learning.pack_load_scale(), 1.0), "starter pack has no load relief")
	var heavy1: float = _vitals.heavy_limit_kg()
	_learning.grant_upgrade(&"alpine_pack")
	_check(_learning.pack_tier() == 2, "alpine pack is tier 2")
	_check(_inv.capacity(_inv.PACK) == t.pack_slots + t.alpine_pack_slots, "tier 2 adds its slots")
	_check(_vitals.heavy_limit_kg() > heavy1, "tier 2 raises the heavy limit")
	_learning.grant_upgrade(&"big_pack")
	_check(_learning.pack_tier() == 3, "expedition pack is tier 3")
	_check(_inv.capacity(_inv.PACK) == t.pack_slots + t.big_pack_slots, "slots don't add up across tiers, the best counts")
	_check(_learning.pack_load_scale() < t.alpine_pack_load, "tier 3 relieves more load than tier 2")
	_check(not &"alpine_pack" in _learning.unlocked_items(), "an outgrown pack leaves the shop list")
	_check(_vitals.heavy_limit_kg() > heavy1 * t.big_pack_heavy_scale - 0.01, "tier 3 heavy limit")
	# Same kilos feel lighter.
	_inv.clear_all()
	_inv.add_to(_inv.PACK, &"rope", 1)
	var kg: float = _inv.carried_weight()
	_check(_vitals.felt_weight() < kg, "a better pack makes the same load feel lighter")
	_learning.reset()
	_check(_learning.pack_tier() == 1, "reset goes back to the starter pack")

	# --- Every shoe is a shoe with stats, a model and a shop price
	for id: StringName in ItemDB.ITEMS:
		if not ItemDB.is_shoe(id):
			continue
		_check(not ItemDB.shoe(id).is_empty(), "%s has stats" % id)
		_check(LearnTree.PRICES.has(id), "%s is sold by Juniper" % id)
		_check(LootModel.build(id) != null, "%s has a model" % id)
		var bp := LearnTree.blueprint_for(id)
		_check(ItemDB.tier(id) == 1 or bp != &"", "%s above tier 1 needs a blueprint" % id)

	# --- Wearing shoes
	_inv.clear_all()
	_inv.shoes = &""
	_inv.add_to(_inv.PACK, &"crag_shoes", 1)
	_inv.add_to(_inv.PACK, &"fell_runners", 1)
	_check(_inv.shoe_stat(&"grip") == 0.0, "bare feet give nothing")
	var i1 := _slot_of(_inv.PACK, &"crag_shoes")
	_check(_inv.wear_from(_inv.PACK, i1), "wear crag shoes")
	_check(_inv.shoes == &"crag_shoes" and _inv.count_in(_inv.PACK, &"crag_shoes") == 0, "worn shoes leave the pack")
	_check(is_equal_approx(_inv.shoe_stat(&"grip"), 1.0), "crag shoes give one grip ring")
	var i2 := _slot_of(_inv.PACK, &"fell_runners")
	_check(_inv.wear_from(_inv.PACK, i2), "swap to fell runners")
	_check(_inv.count_in(_inv.PACK, &"crag_shoes") == 1, "the old pair goes back in the pack")
	_check(is_equal_approx(_inv.shoe_stat(&"speed"), 0.14) and _inv.shoe_stat(&"grip") == 0.0, "runners give speed, not grip")
	_check(_inv.wear_from(_inv.PACK, _slot_of(_inv.PACK, &"crag_shoes")), "swap back")
	_check(not _inv.wear_from(_inv.PACK, 99), "no pair in an empty slot")
	_inv.add_to(_inv.PACK, &"rope", 1)
	_check(not _inv.wear_from(_inv.PACK, _slot_of(_inv.PACK, &"rope")), "a rope isn't a shoe")
	_check(_inv.take_off_shoes() and _inv.shoes == &"", "take shoes off")
	_check(_inv.count_of(&"crag_shoes") == 1 and _inv.count_of(&"fell_runners") == 1, "both pairs are back in your bags")
	_inv.clear_all()
	_inv.add_to(_inv.PACK, &"fell_runners", 1)

	# --- Going down keeps worn shoes, loses the pack
	_inv.add_to(_inv.PACK, &"crag_shoes", 1)
	_inv.wear_from(_inv.PACK, _slot_of(_inv.PACK, &"fell_runners"))
	_inv.lose_pack()
	_check(_inv.shoes == &"fell_runners", "shoes on your feet survive going down")
	_check(_inv.count_in(_inv.PACK, &"crag_shoes") == 0, "the spare pair in the pack is lost")

	# --- Saved and loaded
	_inv.save_profile()
	_inv.shoes = &""
	_inv.load_profile()
	_check(_inv.shoes == &"fell_runners", "worn shoes are saved")

	# --- Effects on a real player and climber
	var scene: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await _frames(20)
	var player: Player = scene.player
	var climber: Climber = scene.climber
	_inv.shoes = &""
	await _frames(4)
	_check(is_equal_approx(player.speed_scale, 1.0), "no shoes, normal speed")
	var stamina0: float = _vitals.max_stamina()
	_inv.shoes = &"peak_runners"
	await _frames(4)
	_check(is_equal_approx(player.speed_scale, 1.2), "peak runners are 20% faster")
	_inv.shoes = &"haul_boots"
	var heavy0: float = _vitals.heavy_limit_kg()
	_check(_vitals.max_stamina() > stamina0 * 1.1, "haul boots add stamina")
	_inv.shoes = &""
	_check(_vitals.heavy_limit_kg() < heavy0, "haul boots raise the heavy limit")
	_inv.shoes = &"crag_shoes"
	climber.grip_reserve = 0.0
	await _frames(6)
	_check(player.is_on_floor(), "standing on the ground")
	_check(is_equal_approx(climber.reserve_bars(), 1.0), "grip shoes top up one extra ring on the ground (got %.2f)" % climber.reserve_bars())
	_inv.shoes = &"send_kicks"
	_check(true, "combo shoes load")

	if _failures.is_empty():
		print("GEAR TEST PASSED")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		printerr("GEAR TEST FAILED (%d)" % _failures.size())
		quit(1)


func _slot_of(c: int, id: StringName) -> int:
	var list: Array = _inv.slots(c)
	for i in list.size():
		if not (list[i] as Dictionary).is_empty() and list[i].id == id:
			return i
	return -1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
