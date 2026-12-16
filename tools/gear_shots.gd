extends SceneTree
## Screenshots of the backpack tiers and shoes UI (inventory, Juniper's shop, learning bench). Needs a display:
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/gear_shots.gd -- <out_dir>

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var out := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.get_viewport().size = Vector2i(1280, 800)
	var inv := root.get_node("Inventory")
	var learning := root.get_node("Learning")
	inv.profile_path = "user://shots_profile.cfg"
	learning.save_path = "user://shots_learning.cfg"
	inv.reset_profile()
	learning.reset()
	root.get_node("Wallet").money = 900
	learning.owns_tent = true
	learning.grant_upgrade(&"alpine_pack")
	for id in [&"crag_shoes", &"fell_runners", &"haul_boots", &"send_kicks"]:
		inv.add_to(inv.PACK, id, 1)
	inv.wear_from(inv.PACK, 5)
	print("loading main")
	var scene := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	for _f in 30:
		await process_frame
	var bag: Node = load("res://scripts/systems/inventory_screen.gd").new()
	root.add_child(bag)
	bag.toggle()
	for _f in 10:
		await process_frame
	print("shot inv")
	await _shot(out, "inventory")
	bag.toggle()
	var shop: Node = load("res://scripts/systems/shop_screen.gd").new()
	root.add_child(shop)
	for id in [&"bp_crag_shoes", &"bp_fell_runners", &"bp_approach_shoes"]:
		learning.learn(id)
	shop.open()
	for _f in 10:
		await process_frame
	await _shot(out, "shop")
	shop.close()
	var bench: Node = load("res://scripts/tent/learning_screen.gd").new()
	root.add_child(bench)
	bench.open()
	for _f in 10:
		await process_frame
	await _shot(out, "bench")
	print("SHOTS DONE")
	quit()


func _shot(out: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
