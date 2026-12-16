extends SceneTree
## Headless test for press-E pickups and the backpack panel:
##   godot --headless --path . --script res://tests/interact_test.gd
## Walking over loot does nothing; E picks it up; E on a backpack opens its contents
## next to your inventory, where right-click, drag-style takes and hold-E work.

var _failures: PackedStringArray = []
var inv: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	inv = root.get_node("Inventory")
	inv.profile_path = "user://test_interact_profile.cfg"
	inv.reset_profile()
	inv.clear_all()
	inv.ensure_axe()
	var scene: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await _frames(20)
	inv.begin_expedition()
	var player: Node3D = scene.get_node("Player")
	var it: Node
	var screen: Node
	for n in scene.get_children():
		if n.has_method(&"press") and n.has_method(&"release"):
			it = n
		if n.has_method(&"open_container"):
			screen = n
	_check(it != null and screen != null, "the canyon has an Interactor and an inventory screen")
	var at: Vector3 = player.global_position + Vector3(8, 0, 0)
	# A loose item: walking over it does nothing, E takes it.
	var pick: Node = load("res://scripts/systems/item_pickup.gd").call(&"spawn", scene, &"geode", 1, player.global_position + Vector3(0, 0, 0))
	await _frames(40)
	_check(inv.count_in(inv.PACK, &"geode") == 0 and is_instance_valid(pick), "standing on loot does not pick it up")
	it.call(&"press")
	await _frames(2)
	it.call(&"release")
	_check(inv.count_in(inv.PACK, &"geode") == 1, "pressing E on it picks it up")
	await _frames(2)
	_check(not is_instance_valid(pick) or pick.is_queued_for_deletion(), "the pickup is gone from the ground")
	# A backpack with stuff in it.
	var items: Array = [{"id": &"pistol", "count": 1}, {"id": &"geode", "count": 1}, {"id": &"energy_bar", "count": 4}]
	inv.death_bag = {"items": items, "where": player.global_position}
	var bag: Node = DeathBag.spawn_saved(scene)
	await _frames(5)
	_check(bag != null, "the backpack is in the world")
	_check(bag.call(&"interact_prompt") == "Open backpack" and float(bag.call(&"interact_hold_seconds")) > 0.0, "prompt: open, hold for take all")
	it.call(&"press")
	await _frames(2)
	it.call(&"release")  # a quick tap
	await _frames(2)
	_check(screen.is_open and screen.get("_ext_open"), "a quick E on the backpack opens its panel")
	_check(inv.count_in(inv.PACK, &"geode") == 1, "opening it takes nothing yet")
	# Take one item by hand (what right-click does after the load bar).
	_check(screen.call(&"take_ext", 0) == 1 and inv.count_in(inv.BELT, &"pistol") == 1, "taking the pistol puts it on the belt")
	_check(screen.call(&"take_ext", 0, -1, inv.STASH) == 0 and inv.count_in(inv.STASH, &"geode") == 0, "a backpack can't be emptied into the stash")
	_check(inv.death_bag.items.size() == 2, "the saved bag shrinks as you take things")
	# Split a stack: take 3 of 4 bars.
	var bars := 0
	for i in items.size():
		if items[i].id == &"energy_bar":
			bars = i
	_check(screen.call(&"take_ext", bars, 3) == 3 and inv.count_in(inv.PACK, &"energy_bar") >= 3, "take some of a stack")
	_check(int(items[items.size() - 1].count) == 1, "one bar left in the bag")
	# Hold E inside the panel takes the rest.
	Input.action_press(&"interact")
	screen.call(&"_unhandled_input", _key_event(true))
	for i in 150:
		await physics_frame
	Input.action_release(&"interact")
	await _frames(3)
	_check(items.is_empty() and inv.death_bag.is_empty(), "holding E in the panel takes everything")
	_check(not screen.is_open, "the panel closes when the bag is empty")
	await _frames(2)
	_check(not is_instance_valid(bag) or bag.is_queued_for_deletion(), "the empty backpack disappears")

	# Full pack: the rest stays in the bag.
	inv.clear_all()
	inv.ensure_axe()
	for i in inv.capacity(inv.PACK):
		inv.add_to(inv.PACK, &"geode", 1)
	var left: Array = [{"id": &"lost_camera", "count": 1}]
	inv.death_bag = {"items": left, "where": player.global_position}
	var bag2: Node = DeathBag.spawn_saved(scene)
	_check(int(bag2.call(&"take_all")) == 1 and not left.is_empty(), "with a full pack the bag keeps what doesn't fit")

	if _failures.is_empty():
		print("INTERACT TEST PASSED")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _key_event(pressed: bool) -> InputEvent:
	var e := InputEventAction.new()
	e.action = &"interact"
	e.pressed = pressed
	return e


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_failures.append(what)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame
