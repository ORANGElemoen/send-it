extends SceneTree
## Headless test for the 17 Dec audit fixes: the ice axe stays on belt slot 1, the
## death bag never holds the axe, a new run forgets the old bag, a full pack keeps
## loot and pitons on the wall, and Juniper sells lamp gear.
## Run: godot --headless --path . --script res://tests/audit_fixes_test.gd

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var inv: Node = root.get_node("Inventory")
	inv.profile_path = "user://test_audit_profile.cfg"
	inv.reset_profile()

	# The axe can't be dragged off slot 1 or swapped out of it.
	inv.begin_expedition()
	_check(not inv.move_to_slot(inv.BELT, 0, inv.BELT, 3), "the axe can't be reordered on the belt")
	_check(not inv.move_to_slot(inv.BELT, 0, inv.PACK, 0), "the axe can't be dragged to the pack")
	inv.add_item(&"rope", 1)
	var rope_slot := -1
	for i in inv.slots(inv.PACK).size():
		if not inv.slots(inv.PACK)[i].is_empty() and inv.slots(inv.PACK)[i].id == &"rope":
			rope_slot = i
	_check(rope_slot >= 0, "rope is in the pack")
	_check(not inv.move_to_slot(inv.PACK, rope_slot, inv.BELT, 0), "nothing swaps the axe out of slot 1")
	_check(inv.slots(inv.BELT)[0].id == inv.AXE, "the axe is still in slot 1")

	# The death bag never holds the axe.
	var lost: Array = inv.lose_pack(Vector3(1, 0, 1))
	_check(not lost.any(func(s: Dictionary) -> bool: return s.id == inv.AXE), "the bag has no axe")
	_check(inv.slots(inv.BELT)[0].id == inv.AXE, "you still own the axe after going down")

	# A new run forgets the old bag and kit.
	_check(not inv.death_bag.is_empty(), "there is a bag to forget")
	inv.reset_profile()
	_check(inv.death_bag.is_empty() and not inv.retry_kit_pending and not inv.kit_outstanding, "a new run forgets the old bag and kit")

	# A full pack leaves loot where it is.
	inv.begin_expedition()
	_check(inv.loot_fits("Lost camera", 4.0, 120), "loot fits in an empty-ish pack")
	var guard := 0
	while inv.loot_fits("Old watch", 0.3, 140) and guard < 100:
		inv.add_loot("Old watch", 0.3, 140)
		guard += 1
	_check(not inv.loot_fits("Old watch", 0.3, 140), "a full pack reports no room")
	inv.reset_profile()

	# A quest reward never vanishes: it overflows to the stash.
	inv.reset_profile()
	inv.stash_open = false
	var guard2 := 0
	while inv.room_for(inv.PACK, &"rope") > 0 and guard2 < 100:
		inv.add_item(&"rope", 1)
		guard2 += 1
	var before: int = inv.count_in(inv.STASH, &"rope")
	_check(inv.give_item(&"rope", 1) == 1 and inv.count_in(inv.STASH, &"rope") == before + 1, "a full pack sends the reward to the stash")
	inv.stash_open = true
	inv.reset_profile()

	# Extracting keeps your pack, and a second trip only reports what that trip added.
	inv.reset_profile()
	inv.begin_expedition()
	inv.add_loot("Lost camera", 4.0, 120)
	var haul1: Dictionary = inv.end_expedition()
	_check(inv.count_in(inv.PACK, &"lost_camera") == 1 and int(haul1.value) > 0, "extracting keeps the loot in your pack")
	inv.begin_expedition()
	inv.add_loot("Old watch", 0.3, 140)
	var haul2: Dictionary = inv.end_expedition()
	_check(int(haul2.value) == 140, "the second trip reports only its own loot (%d)" % int(haul2.value))
	inv.reset_profile()

	# InvIds mirrors Inventory's ids for scripts that can't name the autoload.
	_check(InvIds.PACK == inv.PACK and InvIds.POUCH == inv.POUCH and InvIds.STASH == inv.STASH and InvIds.BELT == inv.BELT, "InvIds matches the container ids")
	_check(InvIds.BELT_SLOTS == inv.BELT_SLOTS and InvIds.NAMES == inv.NAMES and InvIds.AXE == inv.AXE, "InvIds matches the other constants")

	# Juniper sells the lamp and batteries, and not a second axe.
	var stock: Array = load("res://scripts/systems/shop_screen.gd").STOCKS[&"juniper"]
	var ids: Array = stock.map(func(e: Array) -> StringName: return e[0])
	_check(&"headlamp" in ids and &"battery" in ids, "the shop sells the headlamp and batteries")
	_check(not &"climbing_axe" in ids, "the shop doesn't sell a second axe")
	for e: Array in stock:
		_check(ItemDB.has(e[0]), "shop item %s exists" % e[0])

	if _failures.is_empty():
		print("AUDIT FIXES TEST PASSED")
		quit(0)
	else:
		print("AUDIT FIXES TEST FAILED: %d" % _failures.size())
		quit(1)


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok: ", what)
	else:
		print("  FAIL: ", what)
		_failures.append(what)
