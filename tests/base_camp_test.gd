extends SceneTree
## Headless test for Base Camp. Run from the project folder:
##   godot --headless --path . --script res://tests/base_camp_test.gd
## Walks up to the NPCs, takes and hands in quests, shops, gambles, climbs the
## Camp Boulder and rides the shuttle to the canyon.

var _failures: PackedStringArray = []
## Untyped: scripts that use autoloads can't be named here, tests compile first.
var _camp: Node
var _quests: Node
var _npc_count := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Never touch the real save: use a fresh test profile.
	var inv: Node = root.get_node("Inventory")
	inv.profile_path = "user://test_profile.cfg"
	inv.reset_profile()
	inv.clear_all()  # start with nothing, to count what the traders do
	var learning: Node = root.get_node("Learning")
	learning.save_path = "user://test_learning.cfg"
	learning.reset()
	_quests = root.get_node("Quests")
	_quests.reset()
	_camp = load("res://scenes/base_camp.tscn").instantiate()
	root.add_child(_camp)
	current_scene = _camp
	await _frames(20)
	var player: Player = _camp.player
	var box: DialogueBox = _camp.dialogue
	_check(player.is_on_floor(), "player stands on the camp floor")
	_check(get_nodes_in_group(CampNpc.GROUP).size() >= 4, "camp has at least 4 NPCs")
	_check(_camp.nearest_npc() == null, "nobody to talk to at the spawn point")
	_npc_count = get_nodes_in_group(CampNpc.GROUP).size()

	# Old Mags: take the warm-up quest.
	var mags := _npc(&"mags")
	_check(mags.role_alpha() < 0.01, "Mags' role line is hidden from afar")
	await _walk_to(mags)
	await _frames(3)
	print("DBG ", root.get_viewport().get_camera_3d(), " ", (root.get_viewport().get_camera_3d().global_position.distance_to(mags.global_position) if root.get_viewport().get_camera_3d() else -1.0))
	_check(mags.role_alpha() > 0.99, "Mags' role line shows up close (%.2f)" % mags.role_alpha())
	var toast: TipToast = _camp.hud.find_children("*", "TipToast", true, false)[0]
	await _until(func() -> bool: return toast.current != "", 200)
	_check(toast.current == "npc_mags", "walking up to Mags pops a tip (%s)" % toast.current)
	_check(_camp.hud.find_children("*", "Label", true, false).all(func(l: Label) -> bool: return not l.text.begins_with("WASD move")), "no always-on controls list in camp")
	_check(_camp.nearest_npc() == mags, "standing by Old Mags lets you talk to her")
	_camp.talk_to(mags)
	_check(box.is_open() and not player.input_enabled, "talking opens the dialogue and stops the player")
	_check(box._portrait.has_picture(), "the talk card shows the speaker's face")
	_check(get_nodes_in_group(CampNpc.GROUP).size() == _npc_count, "the portrait is not a second Mags in camp")
	var card: Control = box._panel
	_check(card.get_global_rect().position.x > root.get_visible_rect().size.x * 0.5, "the talk card sits at the right edge, not the middle")
	box.choose(0)  # Got any work?
	_check(box.choice_texts()[0] == "Take: Warm-up", "Mags offers the Warm-up quest (%s)" % [box.choice_texts()])
	box.choose(0)
	_check(_quests.state(&"warm_up") == _quests.State.ACTIVE, "Warm-up quest taken")
	box.close()
	_check(player.input_enabled, "closing the dialogue gives control back")

	# Climb the Camp Boulder.
	var b := CampBuilder.BOULDER_POS
	player.global_position = Vector3(b.x, 0.05, b.z + CampBuilder.BOULDER_SIZE.z * 0.5 + 2.5)
	await _frames(10)
	player.debug_move = Vector2(0, -1)
	await _until(func() -> bool: return player.climbing, 400)
	_check(player.climbing, "running at the Camp Boulder starts climbing")
	await _until(func() -> bool: return _quests.state(&"warm_up") == _quests.State.READY, 1200)
	player.debug_move = Vector2.ZERO
	_check(_quests.state(&"warm_up") == _quests.State.READY, "topping out the Camp Boulder completes Warm-up (y %.1f)" % player.global_position.y)

	# Hand it in.
	var money := EconomyLink.money()
	await _walk_to(mags)
	_camp.talk_to(mags)
	box.choose(0)
	_check(box.choice_texts()[0] == "Hand in: Warm-up", "Mags takes the finished quest")
	box.choose(0)
	_check(EconomyLink.money() == money + 50, "Warm-up pays $50 (%d -> %d)" % [money, EconomyLink.money()])
	_check(_quests.state(&"first_send") == _quests.State.AVAILABLE, "finishing Warm-up unlocks First Send")
	box.close()

	# Juniper: buy, sell, and the Lost Axe fetch quest.
	var juniper := _npc(&"juniper")
	await _walk_to(juniper)
	_check(_camp.nearest_npc() == juniper, "can talk to Juniper at the Gear Loft")
	_camp.talk_to(juniper)
	box.choose(0)  # "Let me see your gear." opens the trade window
	var shop: Node = _camp.get("_shop")
	_check(shop.is_open and not box.is_open(), "Juniper's gear opens the shop window")
	money = EconomyLink.money()
	shop.buy(0)  # chalk
	_check(EconomyLink.has_item(&"chalk") and EconomyLink.money() == money - 40, "buying chalk costs 40")
	_check(shop.stock().any(func(e: Dictionary) -> bool: return e.locked), "higher-tier gear is locked until learned")
	money = EconomyLink.money()
	# Outside your tent the stash is out of reach, so the chalk went into the pack.
	var chalk_c := 0
	var chalk_slot := -1
	var pack: Array = root.get_node("Inventory").slots(chalk_c)
	for i in pack.size():
		if not pack[i].is_empty() and pack[i].id == &"chalk":
			chalk_slot = i
	shop.sell(chalk_c, chalk_slot)
	_check(not EconomyLink.has_item(&"chalk") and EconomyLink.money() > money, "selling the chalk pays out")
	shop.close()
	_camp.talk_to(juniper)
	box.choose(2)  # quests
	box.choose(0)
	_check(_quests.state(&"lost_axe") == _quests.State.ACTIVE, "Lost Axe quest taken from Juniper")
	EconomyLink.add_item(&"ice_axe")  # as if carried back from the canyon
	box.choose(box.choice_texts().size() - 1)
	box.choose(2)
	_check(box.choice_texts()[0] == "Hand in: The Lost Axe", "Juniper sees you have the axe")
	money = EconomyLink.money()
	box.choose(0)
	_check(_quests.state(&"lost_axe") == _quests.State.DONE and not EconomyLink.has_item(&"ice_axe")
		and EconomyLink.has_item(&"rope") and EconomyLink.money() == money + 250, "Lost Axe hands in the axe for $250 and a rope")
	box.close()

	# Abandoning a quest (from the tracker): it goes back to Mags to be taken again.
	_quests.call("_set_state", &"pack_mule", _quests.State.AVAILABLE)
	_quests.accept(&"pack_mule")
	_check(_quests.state(&"pack_mule") == _quests.State.ACTIVE, "Pack Mule is active before abandoning")
	var heard := [0]
	_quests.quest_abandoned.connect(func(_id: StringName) -> void: heard[0] += 1)
	_check(_quests.abandon(&"pack_mule") and heard[0] == 1, "abandoning an active quest works and says so")
	_check(_quests.state(&"pack_mule") == _quests.State.AVAILABLE and not _quests.abandon(&"pack_mule"), "an abandoned quest is available again, once")
	var texts: Array = []
	for c: Dictionary in CampDialogue._quest_menu(&"mags", "", "back")["choices"]:
		texts.append(c["text"])
	_check(texts.has("Take: Pack Mule"), "Mags offers an abandoned quest again")

	# The tracker minimises and expands, and K cycles through quests.
	# (loaded at run time: naming the class would compile it before the autoloads exist)
	var tracker_script: GDScript = load("res://scripts/ui/quest_tracker.gd")
	var tracker: Control = tracker_script.new()
	_camp.add_child(tracker)
	_check(not tracker_script.minimised, "the quest list starts expanded")
	tracker.toggle()
	_check(tracker_script.minimised, "Caps Lock minimises the quest list")
	tracker.next_quest()
	_check(not tracker_script.minimised, "next quest opens a minimised list")
	tracker.toggle()
	tracker.toggle()
	tracker.queue_free()

	# Lucky Ray: a bet always ends in one of three outcomes.
	var ray := _npc(&"ray")
	await _walk_to(ray)
	_camp.talk_to(ray)
	for i in 5:
		money = EconomyLink.money()
		box.choose(0)  # bet $20
		var diff := EconomyLink.money() - money
		_check(diff == 20 or diff == 0 or diff == -20, "a $20 bet wins, ties or loses $20 (%d)" % diff)
	box.close()

	# Extraction reports: loot carried out stays in your pack (you stash it yourself).
	inv.begin_expedition()
	inv.add_loot("Lost camera", 4.0, 120)
	inv.end_expedition()
	_check(EconomyLink.has_item(&"lost_camera") and inv.count_in(inv.PACK, &"lost_camera") == 1 and inv.count_in(inv.STASH, &"lost_camera") == 0,
		"loot carried out of the canyon stays in your pack")

	# Pack two chalk (from the stash, as if in your tent), then Dusty: ride to the canyon.
	inv.add_item(&"chalk", 2)
	inv.stash_open = true
	for i in inv.slots(inv.STASH).size():
		if inv.slots(inv.STASH)[i].id == &"chalk":
			inv.move(inv.STASH, i, inv.PACK)
			break
	inv.stash_open = false
	var dusty := _npc(&"dusty")
	await _walk_to(dusty)
	_camp.talk_to(dusty)
	root.get_node("Loading").min_seconds = 0.0
	box.choose(0)
	await _frames(int(1.5 * Engine.physics_ticks_per_second))
	while root.get_node("Loading").active:
		await _frames(5)
	_check(current_scene != null and current_scene.scene_file_path == "res://scenes/main.tscn",
		"the shuttle drives to the canyon (%s)" % (current_scene.scene_file_path if current_scene else "none"))

	# The canyon: what you packed comes along, and everything gets home when you
	# top the tower. Then back to camp.
	if current_scene != null and current_scene.scene_file_path == "res://scenes/main.tscn":
		var main := current_scene
		await _frames(30)
		_check(inv.in_expedition and inv.count_in(inv.PACK, &"chalk") == 2, "the pack comes along to the canyon")
		inv.add_loot("Cash tin", 0.1, 350)
		inv.add_loot("Geode", 3.0, 220)
		main._on_loot_picked("Geode", 3.0, 220)
		_quests._set_state(&"black_diamond", _quests.State.ACTIVE)
		money = EconomyLink.money()
		var tower: ClimbFace
		for f: ClimbFace in get_nodes_in_group("climb_faces"):
			if f.is_extraction:
				tower = f
		(main.get_node("Climber") as Climber).tuning.extract_hold_sec = 0.0  # this test isn't about the beacon hold
		(main.get_node("Player") as Player).teleport(tower.top_point() + Vector3(0, 0.7, 0) - tower.global_basis.z * 2.5)
		await _frames(60)
		await process_frame
		_check(main.finished and EconomyLink.money() == money + 350, "extracting pays the Bolts you found into your wallet")
		_check(inv.count_in(inv.PACK, &"geode") == 1 and inv.count_in(inv.STASH, &"geode") == 0, "loot stays in your pack")
		_check(_quests.state(&"black_diamond") == _quests.State.READY, "topping the tower counts as a black diamond")
		var back := InputEventAction.new()
		back.action = &"return_to_camp"
		back.pressed = true
		main._unhandled_input(back)
		await _frames(30)
		_check(current_scene != null and current_scene.scene_file_path == "res://scenes/base_camp.tscn", "B rides back to Base Camp")

	if _failures.is_empty():
		print("BASE CAMP TEST PASSED")
	else:
		print("BASE CAMP TEST FAILED")
		for f in _failures:
			print("  - " + f)
	quit(0 if _failures.is_empty() else 1)


func _npc(id: StringName) -> CampNpc:
	for n: CampNpc in get_nodes_in_group(CampNpc.GROUP):
		if n.npc_id == id:
			return n
	return null


## Puts the player a step in front of an NPC, on the plaza side.
func _walk_to(npc: CampNpc) -> void:
	var p: Player = _camp.player
	p.debug_move = Vector2.INF
	var away := Vector3(-npc.global_position.x, 0, -npc.global_position.z).normalized()
	p.global_position = npc.global_position + away * 1.6 + Vector3(0, 0.05, 0)
	p.velocity = Vector3.ZERO
	await _frames(8)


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
