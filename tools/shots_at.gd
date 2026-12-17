extends SceneTree
## Screenshots of the open world at given spots, for art audits. Run with a display:
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/shots_at.gd -- <out_dir> x,z[,tag[,y]] ...
## Each spot drops the player on the ground at (x, z) and takes a shot.

func _init() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	var scene := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	var terrain := scene.get_node("Terrain") as WorldTerrain
	var player := scene.get_node("Player") as Player
	for _f in 60:
		await process_frame
	for i in range(1, args.size()):
		var parts := args[i].split(",")
		var x := float(parts[0])
		var z := float(parts[1])
		var tag: String = parts[2] if parts.size() > 2 else str(i)
		var y := float(parts[3]) if parts.size() > 3 else terrain.height_at(x, z) + 1.5
		player.teleport(Vector3(x, y, z))
		for _f in 80:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out_dir.path_join("%s.png" % tag))
	print("SHOTS DONE")
	quit()
