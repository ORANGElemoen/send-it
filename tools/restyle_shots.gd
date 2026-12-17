extends SceneTree
## Baseline/after shots for the character, item and UI restyle. Run with a display:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x900 --script res://tools/restyle_shots.gd -- <out_dir> <tag>
## Shots: game view with HUD, the pause menu, the inventory panel.

func _init() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0]
	var tag: String = args[1]
	DirAccess.make_dir_recursive_absolute(out_dir)
	var scene := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	for _f in 150:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join("%s_game.png" % tag))
	var inv := root.get_node("Inventory")
	for id in [&"bandage", &"first_aid_kit", &"chalk_ball", &"rope", &"energy_bar", &"water_bottle"]:
		if ItemDB.has(id):
			inv.add_to(inv.PACK, id, 1)
	var bag: Node = load("res://scripts/systems/inventory_screen.gd").new()
	root.add_child(bag)
	bag.toggle()
	for _f in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join("%s_inventory.png" % tag))
	bag.toggle()
	var pause: Node = scene.get_node_or_null("PauseMenu")
	if pause != null:
		pause.open()
		for _f in 12:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out_dir.path_join("%s_pause.png" % tag))
	print("SHOTS DONE")
	quit()
