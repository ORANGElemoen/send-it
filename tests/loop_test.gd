extends SceneTree
## Headless test for the death and retry loop: the dropped pack becomes a bag you
## can recover, a second death replaces it, and a retry comes with a starter kit.
## Run: godot --headless --path . --script res://tests/loop_test.gd

var _failures: PackedStringArray = []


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
	inv.death_bag = {}
	inv.retry_kit_pending = false
	inv.kit_outstanding = false

	# Going down with a loaded pack leaves a bag and queues the kit.
	inv.begin_expedition()
	inv.add_loot("Lost camera", 4.0, 120)
	inv.add_loot("Old watch", 0.3, 140)
	var at := Vector3(5, 0, 5)
	var lost: Array = inv.lose_pack(at)
	_check(lost.any(func(s: Dictionary) -> bool: return s.id == &"lost_camera"), "going down loses the pack")
	_check(not inv.death_bag.is_empty() and inv.death_bag.where == at, "the dropped pack is remembered where you fell")
	_check(inv.retry_kit_pending, "a retry kit is queued")
	# Quit and come back: the bag is still remembered, with its items and place.
	var kit_flag: bool = inv.retry_kit_pending
	inv.load_profile()
	_check(not inv.death_bag.is_empty() and inv.death_bag.where == at and inv.death_bag.items.size() == lost.size(),
		"the dropped bag survives quitting and reloading")
	inv.retry_kit_pending = kit_flag
	inv.set_death_bag([], at)
	inv.load_profile()
	_check(inv.death_bag.is_empty(), "an emptied bag stays forgotten after a reload")
	inv.death_bag = {"items": lost, "where": at}
	inv.retry_kit_pending = kit_flag

	# Retrying: kit in the pack, bag still waiting.
	var given: Array = []
	inv.retry_kit_given.connect(func(items: Array) -> void: given.append_array(items))
	inv.begin_expedition()
	_check(not given.is_empty() and inv.count_in(inv.PACK, &"energy_bar") >= 1 and inv.count_in(inv.PACK, &"bandage") >= 1,
		"the retry starts with the starter kit (%s)" % [given])
	_check(not inv.retry_kit_pending and not inv.death_bag.is_empty(), "the kit comes once and the bag is still there")
	# Going down again in the same trip: no second kit.
	inv.lose_pack(Vector3(6, 0, 6))
	_check(not inv.retry_kit_pending, "dying again in one trip doesn't hand out another kit")
	inv.back_at_camp()
	inv.lose_pack(Vector3(7, 0, 7))
	_check(inv.retry_kit_pending, "after a visit to camp the next death earns a kit again")
	inv.back_at_camp()
	inv.begin_expedition()
	inv.lose_pack()  # leaving without extracting: no bag, no kit
	_check(not inv.retry_kit_pending, "giving up on a run queues no kit")

	# The bag in the world (put the first bag back, the checks above replaced it).
	inv.death_bag = {"items": [{"id": &"lost_camera", "count": 1}, {"id": &"old_watch", "count": 1}], "where": at}
	inv.begin_expedition()
	var parent := Node3D.new()
	root.add_child(parent)
	var bag := DeathBag.spawn_saved(parent)
	_check(bag != null and bag.items.size() >= 2, "the saved bag appears in the world")
	var left := bag.take()
	_check(left == 0 and inv.count_in(inv.PACK, &"lost_camera") == 1 and inv.count_in(inv.PACK, &"old_watch") == 1, "taking it all gives the items back")
	_check(inv.death_bag.is_empty(), "a recovered bag is forgotten")
	await process_frame
	_check(not is_instance_valid(bag) or bag.is_queued_for_deletion(), "an empty bag disappears")

	# Going down again before recovering it replaces it.
	inv.lose_pack(Vector3(1, 0, 1))
	inv.death_bag = {"items": [{"id": &"old_watch", "count": 1}], "where": Vector3(9, 0, 9)}
	inv.begin_expedition()
	inv.add_loot("Geode", 3.0, 220)
	inv.lose_pack(Vector3(2, 0, 2))
	var ids: Array = inv.death_bag.items.map(func(x: Dictionary) -> StringName: return x.id)
	_check(&"geode" in ids and not &"old_watch" in ids and inv.death_bag.where == Vector3(2, 0, 2), "going down again replaces the old bag")

	# A full pack can't take everything back: the rest stays in the bag.
	inv.begin_expedition()
	for i in inv.tuning.pack_slots:
		inv.add_loot("Old ice axe", 6.0, 200)
	var bag2 := DeathBag.spawn(parent, [{"id": &"geode", "count": 1}], Vector3(3, 0, 3))
	_check(bag2.take() == 1 and not inv.death_bag.is_empty(), "with a full pack the bag keeps what doesn't fit")
	bag2.queue_free()
	parent.queue_free()
	await _in_game(inv)
	_quests_save()
	_event_quests()
	await _race(inv)

	inv.reset_profile()
	inv.death_bag = {}
	if _failures.is_empty():
		print("LOOP TEST PASSED")
		quit(0)
	else:
		print("LOOP TEST FAILED: %d" % _failures.size())
		quit(1)


## In the canyon: go down, the bag appears; start again, it is still there, with
## the starter kit in your pack; walking onto it gives the pack back.
func _in_game(inv: Node) -> void:
	inv.reset_profile()
	inv.death_bag = {}
	inv.retry_kit_pending = false
	inv.kit_outstanding = false
	root.get_node("MapData").set("path", "user://test_map.cfg")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 20:
		await physics_frame
	var player: Player = main.get_node("Player")
	var vitals: Node = root.get_node("Vitals")
	inv.add_loot("Geode", 3.0, 220)
	player.teleport(Vector3(0, 0.05, 30))
	for i in 30:
		await physics_frame
	var where := player.global_position
	vitals.damage(1000.0, "test")
	await physics_frame
	var bags := get_nodes_in_group(&"death_bags")
	_check(bags.size() == 1, "going down in the canyon leaves a bag where you fell")
	main.queue_free()
	for i in 5:
		await physics_frame
	# Press / : a fresh canyon.
	var again: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(again)
	for i in 20:
		await physics_frame
	var bag2 := get_nodes_in_group(&"death_bags")
	_check(bag2.size() == 1 and (bag2[0] as Node3D).global_position.distance_to(where) < 6.0, "after trying again the bag is still there")
	_check(inv.count_in(inv.PACK, &"energy_bar") >= 1 and inv.count_in(inv.PACK, &"geode") == 0, "the retry has the starter kit, not the geode")
	var p2: Player = again.get_node("Player")
	p2.teleport((bag2[0] as Node3D).global_position + Vector3(0, 0.2, 0))
	for i in 90:
		await physics_frame
	_check(inv.count_in(inv.PACK, &"geode") == 0, "walking onto the bag does nothing")
	var it: Node = again.get_node_or_null("Interactor")
	if it == null:
		for n in again.get_children():
			if n.has_method(&"press") and n.has_method(&"release"):
				it = n
	_check(it != null, "the canyon has an Interactor")
	Input.action_press(&"interact")
	it.call(&"press")
	for i in 150:
		await physics_frame
	Input.action_release(&"interact")
	it.call(&"release")
	_check(inv.count_in(inv.PACK, &"geode") == 1, "holding E on the bag takes everything")
	again.queue_free()
	await physics_frame


## The Extraction Tower has a racing rival: beat it up the wall for a bonus.
func _race(inv: Node) -> void:
	inv.reset_profile()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 30:
		await physics_frame
	var world: Node = main.get_node("CombatWorld")
	var bot: Node = world.race_bot
	_check(bot != null and not bot.started, "a rival waits at the foot of the Extraction Tower")
	_check(is_equal_approx(bot.climber.tuning.climb_speed, world.combat.tuning.race_rival_speed), "it climbs at the race speed")
	var bonus: int = world.combat.tuning.race_bonus_bolts
	# You top out while it is racing you, and it hasn't finished: bonus.
	bot.started = true
	bot.finished = false
	var money: int = inv.get_money()
	main._settle_race()
	_check(inv.get_money() == money + bonus, "topping out first pays the race bonus (+%d)" % (inv.get_money() - money))
	# It got there first: nothing.
	bot.finished = true
	money = inv.get_money()
	main._settle_race()
	_check(inv.get_money() == money, "if the rival got there first there is no bonus")
	# Sneaking up the back while it sleeps isn't a race.
	bot.started = false
	bot.finished = false
	main._settle_race()
	_check(inv.get_money() == money, "no race, no bonus")
	main.queue_free()
	await physics_frame


## Event quests (pitons, the race, the bag): counted while active, saved, paid on hand-in.
func _event_quests() -> void:
	var q: Node = root.get_node("Quests")
	q.path = "user://test_quests_loop.cfg"
	q.reset()
	q._set_state(&"first_send", q.State.DONE)
	q._set_state(&"anchor_point", q.State.AVAILABLE)
	q.report_event(&"piton_placed")
	_check(q.progress(&"anchor_point") == 0, "events before you take the quest don't count")
	q.accept(&"anchor_point")
	q.report_event(&"piton_placed")
	q.report_event(&"piton_caught")
	_check(q.progress(&"anchor_point") == 1 and q.state(&"anchor_point") == q.State.ACTIVE, "a piton counts towards Anchor Point (1 of 3), other events don't")
	_check("(1/3)" in q.describe(&"anchor_point"), "the tracker shows the count (%s)" % q.describe(&"anchor_point"))
	q.report_event(&"piton_placed", -1)
	_check(q.progress(&"anchor_point") == 0, "pulling a piton out takes the count back (no farming)")
	q.report_event(&"piton_placed", -1)
	_check(q.progress(&"anchor_point") == 0, "the count never goes below zero")
	for i in 3:
		q.report_event(&"piton_placed")
	_check(q.state(&"anchor_point") == q.State.READY, "three pitons make it ready")
	q.report_event(&"piton_placed", -1)
	_check(q.state(&"anchor_point") == q.State.READY, "a ready quest stays ready")
	q.reset()
	q.load_progress()
	_check(q.state(&"anchor_point") == q.State.READY, "ready state is saved")
	var money: int = root.get_node("Inventory").get_money()
	root.get_node("Inventory").reset_profile()
	money = root.get_node("Inventory").get_money()
	var reward: String = q.turn_in(&"anchor_point")
	_check(reward != "" and root.get_node("Inventory").get_money() == money + 120 and q.state(&"saved_by_the_peg") == q.State.AVAILABLE,
		"handing in pays and opens Saved by the Peg (%s)" % reward)
	for id in [&"saved_by_the_peg", &"go_back_for_it", &"race_day"]:
		q._set_state(id, q.State.ACTIVE)
	q.report_event(&"piton_caught")
	q.report_event(&"bag_recovered")
	q.report_event(&"race_won")
	_check(q.state(&"saved_by_the_peg") == q.State.READY and q.state(&"go_back_for_it") == q.State.READY and q.state(&"race_day") == q.State.READY,
		"each event readies its own quest")
	# The V7 Project can be finished: the hardest route (the Extraction Tower) grades high enough.
	var tower_grade: int = load("res://scripts/main.gd").EXTRACTION_DIFFICULTY
	_check(tower_grade >= int(q.QUESTS[&"project_v7"]["min_difficulty"]), "the Extraction Tower is hard enough for the V7 Project (V%d)" % tower_grade)
	q.reset()
	q._set_state(&"project_v7", q.State.ACTIVE)
	q.report_send("Extraction Tower", "canyon", 6)
	_check(q.state(&"project_v7") == q.State.ACTIVE, "a V6 doesn't finish the V7 Project")
	q.report_send("Extraction Tower", "canyon", tower_grade)
	_check(q.state(&"project_v7") == q.State.READY, "topping the tower readies the V7 Project")
	# Picking your pack back up BEFORE taking "Go Back for It" still counts when you take it.
	q.reset()
	q._set_state(&"go_back_for_it", q.State.AVAILABLE)
	q.report_event(&"bag_recovered")
	_check(q.state(&"go_back_for_it") == q.State.AVAILABLE, "recovering a bag doesn't touch a quest you haven't taken")
	q.accept(&"go_back_for_it")
	_check(q.state(&"go_back_for_it") == q.State.READY, "taking it after you already got your pack back readies it")
	q.reset()
	q._set_state(&"anchor_point", q.State.AVAILABLE)
	q.report_event(&"piton_placed")
	q.accept(&"anchor_point")
	_check(q.progress(&"anchor_point") == 0, "other quests don't count what you did before taking them")
	q.reset()
	q._set_state(&"go_back_for_it", q.State.AVAILABLE)
	q.report_event(&"bag_recovered")
	q.save_progress()
	q.reset()
	q.load_progress()
	q.accept(&"go_back_for_it")
	_check(q.state(&"go_back_for_it") == q.State.READY, "what you did before survives a save and load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(q.path))
	q.path = q.TEST_SAVE_PATH
	q.reset()


## Quest progress is saved: a handed-in quest stays done after a restart.
func _quests_save() -> void:
	var q: Node = root.get_node("Quests")
	q.path = "user://test_quests_loop.cfg"
	q.reset()
	q._set_state(&"warm_up", q.State.DONE)
	q._set_state(&"first_send", q.State.ACTIVE)
	q.reset()  # as if the game had just started
	_check(q.state(&"warm_up") == q.State.AVAILABLE, "a fresh start knows nothing")
	q.load_progress()
	_check(q.state(&"warm_up") == q.State.DONE and q.state(&"first_send") == q.State.ACTIVE, "quest progress comes back from the save")
	_check(q.state(&"pack_mule") == q.State.LOCKED, "quests that need an unfinished one stay locked")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(q.path))
	q.path = q.TEST_SAVE_PATH
	q.reset()


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok: ", what)
	else:
		print("  FAIL: ", what)
		_failures.append(what)
