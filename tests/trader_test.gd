extends SceneTree
## Headless test for roaming traders: they stand across the open map, buy loot for
## Loose Bolts that sit in the pack (lost on death) and can be tucked in the pouch.
## Run: godot --headless --path . --script res://tests/trader_test.gd

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var inv: Node = root.get_node("Inventory")
	inv.profile_path = "user://test_profile.cfg"
	inv.reset_profile()
	inv.death_bag = {}
	root.get_node("MapData").set("path", "user://test_map.cfg")
	var tuning: Tuning = inv.tuning

	var scene: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 5:
		await process_frame

	# The people on the map.
	var people := get_nodes_in_group(WorldTrader.GROUP)
	var traders: Array[WorldTrader] = []
	for n in people:
		if (n as WorldTrader).is_trader():
			traders.append(n)
	_check(traders.size() == WorldTraders.TRADERS.size(), "all %d traders are on the map (%d)" % [WorldTraders.TRADERS.size(), traders.size()])
	_check(people.size() == WorldTraders.TRADERS.size() + WorldTraders.CAMPERS.size(), "plus the resting climbers (%d people)" % people.size())
	var terrain := scene.get_node("Terrain") as WorldTerrain
	var zones := {}
	for t in traders:
		var p := t.global_position
		zones[int(t.def.zone)] = true
		_check(absf(p.y - terrain.height_at(p.x, p.z)) < 0.5, "%s stands on the ground" % t.display_name())
		_check(terrain.level_at(p.x, p.z) == int(t.def.zone), "%s is in their part of the map" % t.display_name())
	_check(zones.size() == 4, "there is a trader in the valley and on every level up to High Camp")
	for a in traders:
		for b in traders:
			if a != b:
				_check(a.global_position.distance_to(b.global_position) >= tuning.trader_spacing - 1.0, "%s and %s are spread out" % [a.display_name(), b.display_name()])
	_check(scene.get_node_or_null("TraderDesk") != null, "the scene has a trader desk")

	# Prices: more higher up, extra for what they collect.
	var rook := _trader(traders, "rook")
	var hollis := _trader(traders, "hollis")
	_check(rook.pay_rate(&"rope", tuning) > rook.pay_rate(&"lost_camera", tuning), "a trader pays extra for what they collect")
	_check(hollis.pay_rate(&"geode", tuning) > rook.pay_rate(&"geode", tuning), "the high trader pays more")
	_check(rook.offer(&"rope", tuning) > ItemDB.sell_value(&"rope") and hollis.offer(&"geode", tuning) > ItemDB.sell_value(&"geode"), "out here a trader pays more than Base Camp")
	_check(rook.offer(&"climbing_axe", tuning) == 0, "your own axe is worth nothing to them")

	# Selling.
	inv.begin_expedition()
	var money: int = inv.get_money()
	inv.add_loot("Geode", 3.0, 220)
	inv.add_loot("Lost camera", 4.0, 120)
	inv.add_to(inv.PACK, &"chalk", 2)
	var screen = scene.get_node("TraderDesk").screen
	screen.open(hollis)
	_check(screen.is_open and _any_open(), "trading opens the screen")
	var offers = screen.offers()
	_check(offers.size() >= 3 and offers.all(func(o: Dictionary) -> bool: return o.id != &"bolts"), "the screen lists what is in the pack")
	var geode_slot := -1
	for o in offers:
		if o.id == &"geode":
			geode_slot = o.slot
	var want := hollis.offer(&"geode", tuning)
	var paid = screen.sell(geode_slot)
	_check(paid == want and paid > 0, "selling pays the offer (%d)" % paid)
	_check(inv.count_in(inv.PACK, &"bolts") == paid, "the cash is Loose Bolts in the pack")
	_check(inv.get_money() == money, "the wallet doesn't change until you extract")
	_check(inv.count_in(inv.PACK, &"geode") == 0, "the geode is gone")
	var chalk_slot := -1
	for o in screen.offers():
		if o.id == &"chalk":
			chalk_slot = o.slot
	var one = screen.sell(chalk_slot, 1)
	_check(one > 0 and inv.count_in(inv.PACK, &"chalk") == 1, "sell one of a stack")
	_check(not screen.offers().is_empty(), "there is still more to sell")
	var all = screen.sell_everything()
	_check(all > 0 and screen.offers().is_empty(), "sell everything empties the list")
	var loose: int = inv.count_in(inv.PACK, &"bolts")
	_check(loose == paid + one + all, "all the cash is in the pack (%d)" % loose)
	_check(inv.sell_to_trader(0, 1, 0) == 0, "an offer of nothing sells nothing")

	# The table: stage things, see the price, then confirm.
	inv.add_loot("Old watch", 0.3, 140)
	inv.add_to(inv.PACK, &"energy_bar", 3)
	var watch_slot := -1
	var bar_slot := -1
	for o in screen.offers():
		if o.id == &"old_watch":
			watch_slot = o.slot
		if o.id == &"energy_bar":
			bar_slot = o.slot
	_check(screen.stage(watch_slot) == 1 and screen.staged.size() == 1, "dragging a stack puts it on the table")
	_check(screen.staged_total() == hollis.offer(&"old_watch", tuning), "the table shows the price before selling")
	_check(screen.staged_camp_total() == ItemDB.sell_value(&"old_watch") and screen.staged_total() > screen.staged_camp_total(), "and that it beats Base Camp")
	var bars_before: int = inv.count_in(inv.PACK, &"energy_bar")
	_check(screen.stage(bar_slot, 1) == 1 and screen.stage(bar_slot, 1) == 2, "right click adds one at a time")
	screen.unstage(bar_slot, 1)
	_check(screen.staged[bar_slot].count == 1, "and takes one back")
	_check(inv.count_in(inv.PACK, &"old_watch") == 1 and inv.count_in(inv.PACK, &"energy_bar") == bars_before, "nothing is sold until you confirm")
	var before_bolts: int = inv.count_in(inv.PACK, &"bolts")
	var table_total: int = screen.staged_total()
	var got_table = screen.confirm()
	_check(got_table == table_total and inv.count_in(inv.PACK, &"bolts") == before_bolts + table_total, "Sell pays what the table showed")
	_check(inv.count_in(inv.PACK, &"old_watch") == 0 and inv.count_in(inv.PACK, &"energy_bar") == bars_before - 1 and screen.staged.is_empty(), "the table sold, the rest stays in the pack")
	var bolts_slot := -1
	bolts_slot = _slot_of(inv, &"bolts")
	_check(screen.stage(bolts_slot) == 0, "traders won't buy back their own Bolts")
	screen.clear_table()
	loose = inv.count_in(inv.PACK, &"bolts")

	# Risk: go down with cash in the pack and it is gone; tucked in the pouch it is safe.
	var tucked = screen.tuck()
	_check(tucked > 0 and inv.count_in(inv.POUCH, &"bolts") == tucked, "tucking moves Bolts to the pouch")
	var kept: int = inv.count_in(inv.POUCH, &"bolts")
	inv.add_loot("Old watch", 0.3, 140)
	screen.sell(_slot_of(inv, &"old_watch"))
	var exposed: int = inv.count_in(inv.PACK, &"bolts")
	_check(exposed > 0, "fresh cash sits in the pack")
	var lost: Array = inv.lose_pack(Vector3(3, 0, 3))
	_check(lost.any(func(s: Dictionary) -> bool: return s.id == &"bolts" and int(s.count) == exposed), "going down drops the cash with the pack")
	_check(inv.count_in(inv.POUCH, &"bolts") == kept, "the pouch cash survives going down")
	_check(inv.death_bag.items.any(func(s: Dictionary) -> bool: return s.id == &"bolts"), "the dead pack, cash included, can be looted at the bag")

	# Extracting turns cash into wallet money.
	inv.begin_expedition()
	inv.add_loot("Geode", 3.0, 220)
	screen.trader = rook
	var got = screen.sell(_slot_of(inv, &"geode"))
	_check(got > 0, "sold the geode to Rook")
	var before: int = inv.get_money()
	inv.end_expedition()
	_check(inv.get_money() == before + got + kept, "extracting pays out the pack cash and the pouch cash (+%d)" % (got + kept))

	# A full pack can't take the cash: nothing is sold.
	inv.begin_expedition()
	inv.reset_profile()
	inv.begin_expedition()
	for i in inv.capacity(inv.PACK):
		inv.add_to(inv.PACK, &"ice_axe", 1)
	var full: int = inv.used_slots(inv.PACK)
	_check(inv.sell_to_trader(0, 1, 5) > 0 or full == inv.used_slots(inv.PACK), "selling from a full pack either works or changes nothing")

	# Campers give tips.
	var tess := _trader(people, "tess")
	_check(tess != null and not tess.is_trader() and tess.line() != tess.line(), "campers have more than one tip")

	screen.close()
	_check(not screen.is_open and not _any_open(), "closing the screen frees the mouse")

	# Everyone out here talks through the same portrait card as Base Camp.
	var desk: TraderDesk = scene.get_node("TraderDesk")
	var player: Player = desk.player
	var card: DialogueBox = desk.box
	for who in people:
		var wt := who as WorldTrader
		desk.talk_to(wt)
		_check(card.is_open() and card._portrait.has_picture() and not player.input_enabled, "%s opens the portrait card" % wt.display_name())
		_check(card.current_text() != "" and card.current_text() != "...", "%s has something to say" % wt.display_name())
		if wt.is_trader():
			_check(card.choice_texts()[0] == "What are you buying?", "%s offers their buying screen" % wt.display_name())
			card.choose(0)
			_check(not card.is_open() and desk.screen.is_open and desk.screen.trader == wt, "%s: the choice opens the sell screen" % wt.display_name())
			desk.screen.close()
		else:
			_check(card.choice_texts()[0] == "Got any tips?", "%s offers tips" % wt.display_name())
			card.choose(0)
			var seen := {card.current_text(): true}
			for i in 12:
				card.choose(0)  # Another tip?
				seen[card.current_text()] = true
			_check(seen.size() >= 4, "%s gives random tips (%d different)" % [wt.display_name(), seen.size()])
			card.close()
		_check(player.input_enabled and not card.is_open() and not desk.screen.is_open, "%s: control comes back" % wt.display_name())
	var bram := _trader(traders, "bram")
	desk.talk_to(bram)
	card.choose(1)  # Any advice?
	_check(card.current_text() != "", "Bram has advice too")
	card.close()
	if _failures.is_empty():
		print("TRADER TEST PASSED")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _trader(list: Array, id: String) -> WorldTrader:
	for n in list:
		if str((n as WorldTrader).def.id) == id:
			return n
	return null


func _check(cond: bool, what: String) -> void:
	if not cond:
		_failures.append(what)


func _any_open() -> bool:
	return bool((load("res://scripts/systems/inventory_screen.gd") as GDScript).get("any_open"))


func _slot_of(inv: Node, id: StringName) -> int:
	var slots: Array = inv.slots(inv.PACK)
	for i in slots.size():
		if not slots[i].is_empty() and slots[i].id == id:
			return i
	return -1
