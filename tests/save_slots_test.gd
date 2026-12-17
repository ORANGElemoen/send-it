extends SceneTree
## Headless test for save slots: migration, save, load, new run, delete, autosave.
##   godot --headless --path . --script res://tests/save_slots_test.gd
## Must print SAVE SLOTS TEST PASSED. Uses user://test_* files only.

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _wipe(dir: String) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for sub in d.get_directories():
		_wipe(dir + "/" + sub)
		DirAccess.remove_absolute(dir + "/" + sub)
	for f in d.get_files():
		DirAccess.remove_absolute(dir + "/" + f)


func _run() -> void:
	var saves: Node = root.get_node("Saves")
	var Inventory: Node = root.get_node("Inventory")
	var Quests: Node = root.get_node("Quests")
	var Learning: Node = root.get_node("Learning")
	var MapData: Node = root.get_node("MapData")
	var Wallet: Node = root.get_node("Wallet")
	_check(saves.dir == "user://test_saves", "tests use their own saves folder")
	_wipe(saves.dir)
	saves.current_id = ""
	var live: Array[String] = [Inventory.profile_path, Quests.path, Learning.save_path, MapData.path, TutorialProgress.path]
	for p in live:
		DirAccess.remove_absolute(p)

	# An existing save moves into the first slot.
	Wallet.money = 777
	saves.flush_live()
	saves.migrate_existing_save()
	var list: Array[Dictionary] = saves.list_slots()
	_check(list.size() == 1 and list[0].name == "Previous run", "existing save becomes the 'Previous run' slot")
	_check(saves.current_id == list[0].id, "that slot is the current one")
	var first_id: String = list[0].id
	_check(str(list[0].summary).contains("777"), "summary shows Bolts")
	_check(str(list[0].saved_text).length() == 16, "slot carries a date and time")

	# Save under a name, as new.
	Wallet.money = 900
	var second: String = saves.save_run("Big send", true)
	_check(second != first_id and saves.list_slots().size() == 2, "save as new makes a second slot")
	_check(saves.read_meta(second).name == "Big send", "slot is named")
	# Saving again overwrites the current slot (and can rename it).
	Wallet.money = 950
	_check(saves.save_run("Big send 2") == second and saves.list_slots().size() == 2, "save overwrites the current slot")
	_check(saves.read_meta(second).name == "Big send 2", "overwrite renames")

	# Load the first slot back: money returns to 777, current changes.
	_check(saves.load_run(first_id), "load succeeds")
	_check(Wallet.money == 777, "loading restores the money (%d)" % Wallet.money)
	_check(saves.current_id == first_id, "loaded slot is current")
	_check(not saves.load_run("nope"), "loading a missing slot fails")

	# New run: previous run kept, clean profile, new slot.
	Wallet.money = 1234
	var fresh: String = saves.new_run("Fresh")
	_check(fresh != first_id and saves.current_id == fresh, "new run makes and selects a slot")
	_check(Wallet.money == Inventory.tuning.starting_bolts, "new run starts with starting Bolts")
	_check(not TutorialProgress.is_done(), "new run resets tutorial progress")
	_check(saves.list_slots().size() == 3, "old runs are kept")
	saves.load_run(first_id)
	_check(Wallet.money == 1234, "the run left by New Run was autosaved (%d)" % Wallet.money)

	# Autosave writes the current slot.
	Wallet.money = 4321
	saves.autosave()
	saves.load_run(second)
	saves.load_run(first_id)
	_check(Wallet.money == 4321, "autosave wrote the current slot")

	# Delete.
	saves.delete_slot(second)
	_check(saves.list_slots().size() == 2, "delete removes a slot")
	saves.delete_slot(fresh)
	saves.delete_slot(first_id)
	_check(saves.list_slots().is_empty() and saves.current_id == "", "all gone, nothing current")
	saves.autosave()
	_check(saves.list_slots().is_empty(), "autosave doesn't bring a deleted run back")

	# Menu builds and lists runs.
	saves.new_run("Menu run")
	var menu: MainMenu = (load("res://scenes/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await process_frame
	_check(menu.start_button.text == "Continue" and menu.load_button.visible, "menu shows Continue and Load Run with saves")
	menu.call("_show_runs")
	await process_frame
	_check(menu.find_child("Run_" + saves.current_id, true, false) != null, "run list shows the slot")
	menu.queue_free()
	var pause: Node = root.get_node("PauseMenu")
	pause.open()
	pause.open_save()
	pause.find_child("SaveName", true, false).text = "From pause"
	pause.do_save(false)
	_check(saves.current_meta().name == "From pause", "pause menu Save Run names the slot")
	pause.close()

	for id: String in saves.list_slots().map(func(s: Dictionary) -> String: return s.id):
		saves.delete_slot(id)
	_wipe(saves.dir)
	for p in live:
		DirAccess.remove_absolute(p)
	if _failures.is_empty():
		print("SAVE SLOTS TEST PASSED")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, msg: String) -> void:
	if ok:
		print("ok: ", msg)
	else:
		_failures.append(msg)
