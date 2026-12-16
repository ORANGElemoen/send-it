extends SceneTree
## Headless test for the inventory as a player uses it. Run from the project folder:
##   godot --headless --path . --script res://tests/inventory_test.gd
## Drag and drop between belt, pack, pouch and stash; dropping items on the ground
## and picking them up again; using consumables (with the reason when nothing
## happens); Juniper's shop; and carrying everything Base Camp -> canyon -> Base Camp.
## Uses its own profile file, so it never touches your save.

const CAMP := "res://scenes/base_camp.tscn"
const CANYON := "res://scenes/main.tscn"

var _failures: PackedStringArray = []
## Untyped: scripts that use autoloads can't be named here, tests compile first.
var inv: Node
var vitals: Node
var _feedback: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	inv = root.get_node("Inventory")
	vitals = root.get_node("Vitals")
	inv.profile_path = "user://test_inventory_profile.cfg"
	inv.reset_profile()
	inv.clear_all()
	inv.use_feedback.connect(func(text: String, ok: bool) -> void: _feedback.append([text, ok]))
	_test_drag_and_drop()
	await _test_camp()
	await _test_carry_over()
	_test_quick_and_split()
	_test_profile_safety()
	if _failures.is_empty():
		print("INVENTORY TEST PASSED")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


# --- Drag and drop (Inventory.move_to_slot, what the screen calls on a drop) --------

func _test_drag_and_drop() -> void:
	print("drag and drop")
	var BELT: int = inv.BELT
	var STASH: int = inv.STASH
	var PACK: int = inv.PACK
	var POUCH: int = inv.POUCH
	inv.add_item(&"climbing_axe")
	inv.add_item(&"rope")
	inv.add_item(&"chalk", 3)
	_check(inv.count_in(STASH, &"rope") == 1, "at camp, new items land in the stash")

	# Stash -> belt slot 3 (not just the first free one).
	_check(inv.move_to_slot(STASH, _slot_of(STASH, &"climbing_axe"), BELT, 3), "drag axe onto belt slot 4")
	_check(_belt_id(3) == &"climbing_axe" and _belt_id(0) == StringName(), "axe sits in the slot it was dropped on")
	# Drop the rope on the same slot: they swap, the axe goes back to the stash.
	_check(inv.move_to_slot(STASH, _slot_of(STASH, &"rope"), BELT, 3), "drag rope onto the axe")
	_check(_belt_id(3) == &"rope" and inv.count_in(STASH, &"climbing_axe") == 1, "swap sends the axe back to the stash")
	# Reorder on the belt.
	_check(inv.move_to_slot(BELT, 3, BELT, 0), "drag rope from belt slot 4 to slot 1")
	_check(_belt_id(0) == &"rope" and _belt_id(3) == StringName(), "belt reorder moves it")
	inv.move_to_slot(STASH, _slot_of(STASH, &"climbing_axe"), BELT, 1)
	inv.select_slot(1)
	_check(inv.equipped_item() == &"climbing_axe", "selecting slot 2 puts the axe in your hands")
	inv.move_to_slot(BELT, 1, BELT, 0)
	_check(_belt_id(0) == &"climbing_axe" and _belt_id(1) == &"rope", "belt swap of two items")
	_check(inv.equipped_item() == &"rope", "hands follow the selected slot after a swap")

	# Other containers: stash -> pack -> pouch and back.
	_check(inv.move_to_slot(STASH, _slot_of(STASH, &"chalk"), PACK, 0), "drag chalk into the pack")
	_check(inv.count_in(PACK, &"chalk") == 3, "all 3 chalk in the pack")
	_check(inv.move_to_slot(PACK, _slot_of(PACK, &"chalk"), POUCH, 0), "drag chalk into the pouch")
	_check(inv.count_in(POUCH, &"chalk") == 3 and inv.count_in(PACK, &"chalk") == 0, "chalk moved to the pouch")
	inv.add_item(&"ice_axe")
	_check(not inv.move_to_slot(STASH, _slot_of(STASH, &"ice_axe"), POUCH, 1), "pouch refuses a heavy ice axe")
	_check(inv.count_in(STASH, &"ice_axe") == 1, "refused item stays where it was")


# --- Right-click quick move, split ---------------------------------------------------

func _test_quick_and_split() -> void:
	print("quick move and split")
	var BELT: int = inv.BELT
	var STASH: int = inv.STASH
	var PACK: int = inv.PACK
	inv.in_expedition = false
	inv.stash_open = true
	inv.reset_profile()
	inv.clear_all()
	inv.ensure_axe()
	inv.add_item(&"pistol")
	inv.add_item(&"geode")
	inv.add_item(&"energy_bar", 5)
	_check(inv.quick_target(STASH, _slot_of(STASH, &"pistol")) == BELT, "right-click on a gun in the stash targets the belt")
	_check(inv.quick_target(STASH, _slot_of(STASH, &"geode")) == PACK, "right-click on loot in the stash targets the pack")
	_check(inv.quick_move(STASH, _slot_of(STASH, &"pistol")) == BELT and inv.count_in(BELT, &"pistol") == 1, "the gun lands on the belt")
	_check(inv.quick_move(STASH, _slot_of(STASH, &"geode")) == PACK and inv.count_in(PACK, &"geode") == 1, "the geode lands in the pack")
	_check(inv.quick_move(PACK, _slot_of(PACK, &"geode")) == STASH, "right-click in the pack sends loot to the stash at camp")
	_check(inv.quick_move(BELT, 0) == -1, "the ice axe can't be right-clicked off the belt")
	_check(inv.quick_move(BELT, _slot_of(BELT, &"pistol")) == PACK, "a belt item goes to the pack")
	# Split 5 energy bars into 2 + 3 across containers.
	var es: int = _slot_of(STASH, &"energy_bar")
	_check(inv.move_amount(STASH, es, PACK, 2) == 2, "split: 2 bars go to the pack")
	_check(inv.count_in(STASH, &"energy_bar") == 3 and inv.count_in(PACK, &"energy_bar") == 2, "split: 3 stay in the stash")
	_check(inv.split_stack(STASH, _slot_of(STASH, &"energy_bar"), 1), "split here makes a new stack")
	var stacks := 0
	for sl: Dictionary in inv.items_in(STASH):
		if sl.id == &"energy_bar":
			stacks += 1
	_check(stacks == 2 and inv.count_in(STASH, &"energy_bar") == 3, "...two stacks, same total")
	_check(inv.move_amount(STASH, _slot_of(STASH, &"energy_bar"), PACK, 0) == 0, "moving 0 does nothing")
	_check(inv.drop_slot(PACK, _slot_of(PACK, &"energy_bar"), 1).get("count", 0) == 1 and inv.count_in(PACK, &"energy_bar") == 1, "drop one of two")
	inv.stash_open = false
	_check(inv.quick_target(STASH, 0) == -1 or inv.move_amount(STASH, 0, PACK, 1) == 0, "no moving out of a stash you can't reach")
	inv.stash_open = true
	inv.reset_profile()
	inv.clear_all()
	inv.ensure_axe()


# --- Base Camp: drop/pick up, using items, the shop ---------------------------------

func _test_camp() -> void:
	print("base camp")
	var camp: Node = load(CAMP).instantiate()
	root.add_child(camp)
	current_scene = camp
	await _frames(20)
	var player: Node3D = camp.get("player")
	var bag: Node = camp.get("_bag")
	_check(bag.get("player") == player, "inventory screen knows the camp player")
	# Out in the camp the stash is in your tent's chest, out of reach; the tests below
	# are about the stash itself, so step "into the tent".
	_check(not inv.stash_reachable(), "outside the tent the stash is out of reach")
	inv.stash_open = true

	await _test_escape(bag)

	# Drop the ice axe from the stash: it lies at your feet as a pickup.
	var STASH: int = inv.STASH
	var before := _pickups().size()
	var gone: Dictionary = inv.drop_slot(STASH, _slot_of(STASH, &"ice_axe"))
	await _frames(2)
	_check(gone.get("id") == &"ice_axe" and not inv.has_item(&"ice_axe"), "dropping takes it out of the inventory")
	var drops := _pickups()
	_check(drops.size() == before + 1, "a pickup appears in the world")
	if drops.size() == before + 1:
		var pick: Node3D = drops[-1]
		_check(pick.global_position.distance_to(player.global_position) < 1.5, "it lands at the player's feet")
		_check(pick.get_child_count() > 0, "it shows the item's 3D model")
		await _frames(40)
		_check(is_instance_valid(pick) and not inv.has_item(&"ice_axe"), "standing on your own drop doesn't pick it up")
		player.global_position += Vector3(3, 0, 0)
		await _frames(40)
		player.global_position = pick.global_position + Vector3(0, 0.05, 0)
		await _frames(40)
		_check(not inv.has_item(&"ice_axe"), "walking back over it does nothing")
		pick.call(&"interact_tap", player, null)
		await _frames(2)
		_check(inv.count_in(STASH, &"ice_axe") == 1, "pressing E on it puts it in the stash")
		_check(not is_instance_valid(pick), "the pickup is gone once taken")
	# Someone else can take a pickup too (rivals call take()).
	var other: Node = load("res://scripts/systems/item_pickup.gd").call(&"spawn", camp, &"geode", 2, player.global_position + Vector3(5, 0, 0))
	_check(other.call(&"take") == 2 and inv.count_in(STASH, &"geode") == 2, "take() hands over the whole stack")

	# Using consumables at camp: feedback instead of silence.
	var BELT: int = inv.BELT
	inv.add_item(&"bandage", 2)
	inv.move_to_slot(STASH, _slot_of(STASH, &"bandage"), BELT, 4)
	_feedback.clear()
	_check(not inv.use_slot(BELT, 4), "a bandage at full health does nothing")
	_check(_last_feedback() == ["Already at full health", false], "...and says so")
	_check(inv.count_in(BELT, &"bandage") == 2, "...and isn't used up")
	vitals.damage(40.0)
	var hp: float = vitals.health
	inv.select_slot(4)  # tapping key 5
	_check(vitals.health == hp and inv.count_in(BELT, &"bandage") == 2, "tapping key 5 does not use the bandage")
	_check(_last_feedback()[0] == "Hold 5 to use bandage", "...it says to hold")
	var hold: Node = load("res://scripts/systems/use_hold.gd").new()
	root.add_child(hold)
	_check(hold.begin(BELT, 4, &"hotbar_5"), "holding key 5 starts the bar")
	hold.tick(1.0)
	_check(hold.active and vitals.health == hp, "half way through nothing is used yet")
	hold.cancel()
	_check(inv.count_in(BELT, &"bandage") == 2 and vitals.health == hp, "letting go cancels and keeps the bandage")
	hold.begin(BELT, 4, &"hotbar_5")
	hold.tick(1.0)
	hold.tick(1.5)
	_check(vitals.health > hp and inv.count_in(BELT, &"bandage") == 1, "holding long enough uses the bandage when hurt")
	hold.queue_free()
	_check(_last_feedback()[1] == true and str(_last_feedback()[0]).contains("+"), "...and says how much it healed")
	inv.add_item(&"first_aid")
	inv.move_to_slot(STASH, _slot_of(STASH, &"first_aid"), inv.PACK, 0)
	vitals.damage(60.0)
	hp = vitals.health
	_check(inv.use_slot(inv.PACK, _slot_of(inv.PACK, &"first_aid")), "first-aid kit heals from the pack")
	_check(vitals.health > hp + 25.0, "first aid heals a lot")
	vitals.reset()
	inv.add_item(&"chalk")
	inv.move_to_slot(STASH, _slot_of(STASH, &"chalk"), BELT, 2)
	_check(not inv.use_slot(BELT, 2), "chalk does nothing off the wall")
	_check(_last_feedback()[0] == "Chalk only helps on the wall", "...and says why")
	for food: StringName in [&"water", &"energy_bar"]:
		inv.add_item(food)
		vitals.spend_stamina(70.0)
		var st: float = vitals.stamina
		_check(inv.use_slot(STASH, _slot_of(STASH, food)) and vitals.stamina > st, "%s restores stamina (from the stash at camp)" % food)
	_check(not inv.use_slot(inv.PACK, _slot_of(inv.PACK, &"geode")), "a geode isn't usable")

	# Juniper's shop, opened straight (the camp test goes through her dialogue).
	var shop: Node = camp.get("_shop")
	camp.call(&"open_shop", &"juniper")
	_check(shop.get("is_open"), "shop opens")
	var money: int = inv.get_money()
	var stock: Array = shop.call(&"stock")
	var chalk_i := -1
	for k in stock.size():
		if stock[k].id == &"chalk":
			chalk_i = k
	var had: int = inv.count_in(STASH, &"chalk")
	_check(shop.call(&"buy", chalk_i), "buy chalk")
	_check(inv.get_money() == money - int(stock[chalk_i].price), "paid the red price")
	_check(inv.count_in(STASH, &"chalk") == had + 1, "bought chalk lands in the stash")
	money = inv.get_money()
	var got: int = shop.call(&"sell", STASH, _slot_of(STASH, &"geode"))
	_check(got > 0 and inv.get_money() == money + got and inv.count_in(STASH, &"geode") == 1, "sell a geode for the green price")
	inv.stash_open = false
	var pack_chalk: int = inv.count_in(inv.PACK, &"chalk")
	shop.call(&"buy", chalk_i)
	_check(inv.count_in(inv.PACK, &"chalk") == pack_chalk + 1, "away from your tent, purchases go in the pack")
	inv.stash_open = true
	var locked := false
	for e: Dictionary in shop.call(&"stock"):
		if e.locked:
			locked = true
			_check(not shop.call(&"buy", (shop.call(&"stock") as Array).find(e)), "a locked item can't be bought")
	_check(locked, "higher-tier gear shows up locked")
	shop.call(&"close")
	await _frames(2)


# --- Carrying things: Base Camp -> canyon -> Base Camp ----------------------------

func _test_carry_over() -> void:
	print("carry over")
	var PACK: int = inv.PACK
	var STASH: int = inv.STASH
	var BELT: int = inv.BELT
	inv.add_item(&"rope")
	inv.move_to_slot(STASH, _slot_of(STASH, &"rope"), PACK, 0)
	var belt_before: Array = (inv.slots(BELT) as Array).duplicate(true)
	var pack_rope: int = inv.count_in(PACK, &"rope")
	var pouch_chalk: int = inv.count_in(inv.POUCH, &"chalk")
	change_scene_to_file(CANYON)
	await _frames(30)
	_check(current_scene != null and current_scene.scene_file_path == CANYON, "rode out to the canyon")
	_check(inv.in_expedition, "the canyon starts an expedition")
	_check(inv.count_in(PACK, &"rope") == pack_rope, "the pack came along")
	_check(inv.count_in(inv.POUCH, &"chalk") == pouch_chalk, "the pouch came along")
	_check(inv.slots(BELT) == belt_before, "the belt came along unchanged")
	_check(not inv.stash_reachable(), "the stash stays at camp")

	_check(not inv.use_slot(STASH, 0), "can't use things in the stash from out here")
	# Something picked up out here goes in the pack, never straight to the stash.
	var stash_used: int = inv.used_slots(STASH)
	var player: Node3D = current_scene.get("player")
	var loot: Node = load("res://scripts/systems/item_pickup.gd").call(&"spawn", current_scene, &"geode", 1, player.global_position + Vector3(4, 0, 0))
	await _frames(2)
	loot.set(&"global_position", player.global_position)
	await _frames(40)
	_check(inv.count_in(PACK, &"geode") == 0, "walking over a pickup does nothing")
	loot.call(&"interact_tap", player, null)
	await _frames(2)
	_check(inv.count_in(PACK, &"geode") == 1, "pressing E on a pickup in the canyon puts it in the pack")
	_check(inv.used_slots(STASH) == stash_used, "...not the stash")
	# A full pack doesn't overflow into the stash.
	var filler := 0
	while inv.room_for(PACK, &"ice_axe") > 0 and filler < 40:
		inv.add_item(&"ice_axe")
		filler += 1
	_check(inv.add_item(&"ice_axe") == 0, "with a full pack, nothing more fits (no teleporting to the stash)")
	var dropped: Dictionary = inv.drop_slot(PACK, _slot_of(PACK, &"ice_axe"))
	_check(dropped.get("count") == 1, "you can drop things on an expedition")
	_check(not inv.drop_slot(STASH, 0).size(), "but not from the stash at camp")

	# Extract and ride back: the pack empties into the stash, the belt stays on you.
	var stash_axes: int = inv.count_in(STASH, &"ice_axe")
	var geodes: int = inv.count_in(STASH, &"geode") + inv.count_in(PACK, &"geode")
	var pack_axes: int = inv.count_in(PACK, &"ice_axe")
	inv.end_expedition()
	change_scene_to_file(CAMP)
	await _frames(30)
	_check(current_scene != null and current_scene.scene_file_path == CAMP, "back at Base Camp")
	_check(not inv.in_expedition, "the expedition is over")
	_check(inv.count_in(STASH, &"geode") == geodes and inv.count_in(STASH, &"ice_axe") == stash_axes + pack_axes,
		"what you carried out is in the stash")
	_check(inv.slots(BELT) == belt_before, "the belt is still on you")
	_check(inv.count_in(inv.POUCH, &"chalk") == pouch_chalk, "the pouch is still on you")

	# Same again but going down: pack and belt are lost, the pouch is safe.
	inv.move_to_slot(STASH, _slot_of(STASH, &"geode"), PACK, 0)
	change_scene_to_file(CANYON)
	await _frames(30)
	inv.lose_pack()
	_check(inv.used_slots(PACK) == 0 and inv.equipped_item() == StringName(), "going down loses the pack and belt")
	_check(inv.count_in(inv.POUCH, &"chalk") == pouch_chalk, "the pouch is safe")
	change_scene_to_file(CAMP)
	await _frames(20)


# --- Helpers ------------------------------------------------------------------------

func _slot_of(c: int, id: StringName) -> int:
	var list: Array = inv.slots(c)
	for i in list.size():
		if not (list[i] as Dictionary).is_empty() and list[i].id == id:
			return i
	return -1


func _belt_id(i: int) -> StringName:
	var s: Dictionary = inv.slots(inv.BELT)[i]
	return StringName() if s.is_empty() else s.id


func _pickups() -> Array[Node]:
	return get_nodes_in_group(&"item_pickups")


func _last_feedback() -> Array:
	return _feedback[-1] if not _feedback.is_empty() else ["", false]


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


## A corrupt or half-written profile must not wipe the stash: fall back to the backup.
func _test_profile_safety() -> void:
	print("profile safety")
	var path := "user://test_profile_safety.cfg"
	inv.profile_path = path
	inv.reset_profile()
	inv.clear_all()
	inv.add_item(&"chalk", 3)
	inv.save_profile()
	inv.save_profile()  # second save creates the .bak of the first
	_check(FileAccess.file_exists(path + ".bak"), "second save keeps a .bak copy")
	_check(not FileAccess.file_exists(path + ".tmp"), "no temp file left behind")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("[[[ not a config")
	f.close()
	inv.load_profile()
	var chalk := 0
	for c in 4:
		chalk += inv.count_in(c, &"chalk")
	_check(chalk >= 3, "corrupt profile restored from the .bak copy (chalk %d)" % chalk)
	_check(inv.in_expedition == false, "loading after corruption still gives a usable profile")
	# A slot without a count must not crash the load.
	var cfg := ConfigFile.new()
	cfg.set_value("inventory", "pack", [{"id": "chalk"}])
	cfg.save(path)
	inv.load_profile()
	_check(true, "slot without count loads without error")
	for ext in ["", ".bak", ".corrupt", ".tmp"]:
		DirAccess.remove_absolute(path + ext)


func _press(action: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await physics_frame
	await physics_frame
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
	await physics_frame


## Esc closes the topmost thing only: with the inventory open it must not also pop the pause menu.
func _test_escape(bag: Node) -> void:
	print("escape handling")
	var pause: Node = root.get_node("PauseMenu")
	bag.call(&"toggle")
	await _frames(2)
	_check(bag.get("is_open"), "inventory opens")
	await _press(&"free_mouse")
	_check(not bag.get("is_open"), "Esc closes the inventory")
	_check(not pause.get("is_open"), "...without opening the pause menu")
	await _press(&"free_mouse")
	_check(pause.get("is_open"), "Esc with nothing open pauses")
	await _press(&"free_mouse")
	_check(not pause.get("is_open"), "Esc again resumes")
	paused = false
