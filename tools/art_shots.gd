extends SceneTree
## Screenshots of the open world for art reviews. Run with a display:
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/art_shots.gd -- <out_dir> <tag>
## Takes a shot at the start and after each stage teleport (Ctrl+1-5 / caves).

func _init() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0]
	var tag: String = args[1]
	DirAccess.make_dir_recursive_absolute(out_dir)
	var scene := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	var stages := scene.find_child("MapStages", true, false) as MapStages
	for i in range(-1, 5):
		stages.teleport(i)
		for _f in 90:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out_dir.path_join("%s_%d.png" % [tag, i + 1]))
	print("SHOTS DONE")
	quit()
