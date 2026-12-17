extends SceneTree
## Headless test for money, inventory, health and stamina. Run from the project folder:
##   godot --headless --path . --script res://tests/systems_test.gd
## Uses its own profile file, so it never touches your save.

var _failures: PackedStringArray = []
var inv: Node
var wallet: Node
var vitals: Node


func _initialize() -> void:
	# Orange's own tuning.tres may have cheats on; tests check the real rules.
	var _cheat_t: Tuning = load("res://tuning/tuning.tres")
	_cheat_t.god_mode = false
	_cheat_t.infinite_grip = false
	_cheat_t.fly_enabled = false
	_cheat_t.noclip = false
	_run.call_deferred()


func _run() -> void:
	inv = root.get_node("Inventory")
	wallet = root.get_node("Wallet")
	vitals = root.get_node("Vitals")
	inv.profile_path = "user://test_profile.cfg"
	inv.reset_profile()
	_test_inventory()
	await _test_in_game()
	if _failures.is_empty():
		print("SYSTEMS TEST PASSED")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _test_inventory() -> void:
	var t: Tuning = inv.tuning
	_check(wallet.get_money() == t.starting_bolts, "new profile starts with %d Bolts" % t.starting_bolts)
	_check(inv.has_item(&"chalk", 2), "starter kit has chalk")

	# Base Camp API.
	inv.add_money(100)
	_check(inv.get_money() == t.starting_bolts + 100, "add_money")
	_check(not inv.spend_money(999999), "can't overspend")
	_check(inv.spend_money(50), "spend_money")
	var heard: Array[StringName] = []
	inv.item_added.connect(func(id: StringName, _n: int) -> void: heard.append(id))
	_check(inv.add_item(&"ice_axe") == 1 and inv.has_item(&"ice_axe"), "add_item / has_item")
	_check(heard.has(&"ice_axe"), "item_added signal fires (for quests)")
	_check(inv.count_in(inv.STASH, &"ice_axe") == 1, "at camp, add_item goes to the stash")
	var money: int = inv.get_money()
	_check(inv.sell_item(&"ice_axe") == ItemDB.sell_value(&"ice_axe") and inv.get_money() == money + ItemDB.sell_value(&"ice_axe"), "sell_item pays the item's value")
	_check(not inv.has_item(&"ice_axe"), "sold item is gone")
	_check(inv.buy_item(&"rope", 1, 40) and inv.has_item(&"rope"), "buy_item")
	_check(not inv.remove_item(&"geode"), "remove_item fails for items you don't have")

	# Stacks and the pouch.
	inv.add_item(&"chalk", 7)
	_check(inv.count_in(inv.STASH, &"chalk") == 10, "chalk stacks (10 in the stash)")
	_check(inv.room_for(inv.POUCH, &"ice_axe") == 0, "the pouch won't take a 6 kg ice axe")

	# Expedition: pack lost, pouch safe, bolts paid out only if you get home.
	inv.begin_expedition()
	_check(not inv.move(inv.STASH, 0, inv.PACK), "stash is locked during an expedition")
	inv.add_loot("Lost camera", 4.0, 120)
	inv.add_loot("Cash tin", 0.5, 150)
	_check(inv.count_in(inv.PACK, &"lost_camera") == 1 and inv.count_in(inv.PACK, &"bolts") == 150,
		"loot goes in the pack, cash as Loose Bolts")
	var camera_slot := _slot_of(inv.PACK, &"lost_camera")
	_check(not inv.move(inv.PACK, camera_slot, inv.POUCH), "a 4 kg camera won't fit in the pouch")
	_check(inv.move(inv.PACK, _slot_of(inv.PACK, &"bolts"), inv.POUCH), "cash moves into the pouch")
	var lost: Array = inv.lose_pack()
	_check(lost.any(func(s: Dictionary) -> bool: return s.id == &"lost_camera"), "going down loses the camera in the pack")
	_check(inv.slots(inv.PACK).is_empty(), "pack is empty after going down")
	_check(inv.count_in(inv.POUCH, &"bolts") == 150, "cash in the pouch survives")
	money = inv.get_money()
	inv.begin_expedition()
	inv.add_loot("Cash tin", 0.5, 30)
	var haul: Dictionary = inv.end_expedition()
	_check(int(haul.get("bolts", 0)) == 180 and inv.get_money() == money + 180, "extracting pays all carried cash into the wallet (%s)" % haul)
	_check(inv.count_in(inv.POUCH, &"bolts") == 0, "pouch cash was paid out")

	# Pack full.
	inv.reset_profile()
	inv.begin_expedition()
	for i in t.pack_slots:
		inv.add_loot("Old ice axe", 6.0, 200)
	_check(not inv.pack_has_room_for(&"lost_camera"), "pack fills up at %d slots" % t.pack_slots)

	# Saving.
	inv.lose_pack()
	inv.add_money(77)
	var before: int = inv.get_money()
	inv.load_profile()
	_check(inv.get_money() == before, "money is saved and loaded")
	inv.reset_profile()


func _test_in_game() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)
	var player: Player = main.get_node("Player")
	var climber: Climber = main.get_node("Climber")
	_check(inv.in_expedition, "the test wall starts an expedition")
	_check(is_equal_approx(climber.carried_weight, inv.carried_weight()), "climber carries the pack's weight")

	# Combat on the ground costs health.
	var world := main.get_node_or_null("CombatWorld")
	if world != null:
		await _frames(10)
		var before: float = vitals.health
		var landed: bool = world.combat.hit(climber, &"axe", player.global_position + Vector3(1, 0, 0))
		_check(landed and vitals.health < before, "an axe hit on the ground costs health (%.0f -> %.0f)" % [before, vitals.health])
		vitals.heal(100)

	# Fall damage.
	var hp: float = vitals.health
	player.landed.emit(10.0, true)
	_check(vitals.health < hp, "a 10 m fall hurts (%.0f -> %.0f)" % [hp, vitals.health])
	vitals.heal(100)

	# Grip and stamina are separate (Orange, 15 Dec).
	climber.grip = climber.tuning.max_grip
	vitals.stamina = 0.0
	await _frames(3)
	_check(climber.grip > climber.tuning.max_grip - 0.5, "no stamina doesn't cap grip (%.0f)" % climber.grip)
	_check(not player.can_sprint and not player.can_jump, "exhausted: no sprint, no jump")
	await _frames(int(Engine.physics_ticks_per_second * 3.0))
	_check(vitals.stamina > 30.0 and player.can_sprint, "stamina comes back standing still (%.0f)" % vitals.stamina)

	# Hotbar: starter belt, keys 1-5.
	_check(inv.equipped_item() == &"climbing_axe", "starts with the ice axe in hand")
	var heard: Array[StringName] = []
	inv.equipped_changed.connect(func(id: StringName) -> void: heard.append(id))
	inv.select_slot(3)
	_check(inv.equipped_item() == &"" and heard.has(&""), "4 (empty) puts your hands down")
	var chalk_before: int = inv.count_in(inv.BELT, &"chalk")
	climber.grip = 20.0
	inv.select_slot(1)
	_check(inv.count_in(inv.BELT, &"chalk") == chalk_before, "tapping 2 doesn't use chalk")
	var hold: Node = load("res://scripts/systems/use_hold.gd").new()
	root.add_child(hold)
	hold.begin(inv.BELT, 1, &"hotbar_2")
	hold.tick(2.0)
	hold.queue_free()
	_check(inv.count_in(inv.BELT, &"chalk") == chalk_before - 1 and inv.equipped_item() == &"",
		"holding 2 uses chalk without changing what's in hand")
	inv.cycle_slot(1)
	_check(inv.equipped_item() == &"climbing_axe", "the wheel skips consumables and wraps around")

	# Items.
	climber.grip = 20.0
	vitals.stamina = 100.0
	_check(inv.use_item(&"chalk") and climber.grip > 50.0, "chalk refills grip (%.0f)" % climber.grip)
	vitals.damage(40.0)
	var hurt: float = vitals.health
	_check(inv.use_item(&"bandage") and vitals.health > hurt, "a bandage heals")

	# Sprinting drains stamina.
	vitals.stamina = 100.0
	player.velocity = Vector3(player.tuning.ground_sprint_speed, 0, 0)
	await _frames(2)
	_check(vitals.stamina < 100.0, "sprinting costs stamina (%.1f)" % vitals.stamina)
	player.velocity = Vector3.ZERO

	# Heavy pack: no sprinting.
	for i in 3:
		inv.add_loot("Old ice axe", 6.0, 200)
	await _frames(2)
	_check(not player.can_sprint, "an 18 kg pack stops sprinting (%.1f kg)" % inv.carried_weight())

	# Going down.
	var dropped: Array = []
	inv.pack_dropped.connect(func(items: Array, _w: Vector3) -> void: dropped.append_array(items))
	vitals.damage(1000.0)
	await _frames(2)
	_check(vitals.is_downed and not player.input_enabled, "0 health: you go down")
	_check(inv.slots(inv.PACK).is_empty() and not dropped.is_empty(), "the pack drops where you fell")
	main.queue_free()
	await _frames(2)
	inv.reset_profile()


func _slot_of(c: int, id: StringName) -> int:
	var list: Array = inv.slots(c)
	for i in list.size():
		if list[i].id == id:
			return i
	return -1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_failures.append(what)
