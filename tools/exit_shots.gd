extends SceneTree
## Screenshots of the three summit towers. Run with a display:
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/exit_shots.gd -- <out_dir> [open_exit 0-2]

func _init() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0]
	if args.size() > 1:
		MapStages.force_open = int(args[1]) + 1
	DirAccess.make_dir_recursive_absolute(out_dir)
	var scene := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	var terrain = scene.get_node("Terrain")
	var player = scene.get_node("Player")
	var rig = scene.get_node("CameraRig")
	for _f in 90:
		await process_frame
	var map = scene.get_node("MapStages")
	rig.yaw = 0.0
	# From in front of the towers, looking north along the summit.
	player.teleport(Vector3(60, 170.5, -446))
	for _f in 50:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join("exits_1_summit_front.png"))
	var n := 0
	for s in map.stages():
		if s.has_method(&"summit_point"):
			n += 1
			player.teleport(s.summit_point() + Vector3(0, 0.3, 3.0))
			for _f in 50:
				await process_frame
			await RenderingServer.frame_post_draw
			var tag: String = "open" if s.is_open_exit() else "closed"
			root.get_texture().get_image().save_png(out_dir.path_join("exits_%d_%s_%s.png" % [n + 1, tag, String(s.stage_name).replace(" ", "_")]))
	print("SHOTS DONE open=", map.open_exit)
	quit()
