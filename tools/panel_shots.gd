extends SceneTree
## Screenshots of the tuning panel. Run with a display:
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/panel_shots.gd -- <out_dir>
## Shot 1: folded sections. Shot 2: a few open. Shot 3: flying with a search.

func _init() -> void:
	await process_frame
	var out_dir: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	var scene := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	for _f in 90:
		await process_frame
	var panel = scene.get_node("DebugPanel")
	panel.visible = true
	for _f in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join("panel_1_folded.png"))
	panel._open["Climbing"] = true
	panel._open["Debug"] = true
	for s in panel._sections:
		panel._sync_open(s)
	panel._apply("max_grip", 80.0)
	for _f in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join("panel_2_open.png"))
	panel._search.text = "fly"
	panel._apply_filter()
	scene.get_node("Player").set_flying(true)
	for _f in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join("panel_3_search.png"))
	print("SHOTS DONE")
	quit()
