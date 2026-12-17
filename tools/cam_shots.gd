extends SceneTree
## Free-camera screenshots of the open world, with the HUD hidden, for art audits. Run with a display:
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/cam_shots.gd -- <out_dir> tag:cx,cy,cz:tx,ty,tz ...
## The player is parked at the camera so the area around it is loaded and drawn.

func _init() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	var scene := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	var player := scene.get_node("Player") as Player
	for _f in 60:
		await process_frame
	for l in scene.find_children("*", "CanvasLayer", true, false):
		(l as CanvasLayer).visible = false
	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.far = 800.0
	scene.add_child(cam)
	for i in range(1, args.size()):
		var parts := args[i].split(":")
		var c := parts[1].split(",")
		var t := parts[2].split(",")
		var cp := Vector3(float(c[0]), float(c[1]), float(c[2]))
		player.teleport(cp + Vector3(0, 4, 0))
		for _f in 70:
			await process_frame
		cam.global_position = cp
		cam.look_at(Vector3(float(t[0]), float(t[1]), float(t[2])))
		cam.make_current()
		for _f in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out_dir.path_join("%s.png" % parts[0]))
	print("SHOTS DONE")
	quit()
