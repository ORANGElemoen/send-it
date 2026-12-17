extends SceneTree
## Side-on screenshots of the Base Camp Shuttle and the tutorial van, to check their wheels
## touch the ground. Run with a display:
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/vehicle_shots.gd -- <out_dir>

func _init() -> void:
	await process_frame
	var out_dir: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	var jobs := [
		["res://scenes/base_camp.tscn", CampBuilder.VAN_POS, "base_camp_shuttle"],
		["res://scenes/getting_started.tscn", TrailheadBuilder.VAN_POS, "tutorial_van"],
	]
	for j in jobs:
		var scene := (load(j[0]) as PackedScene).instantiate()
		root.add_child(scene)
		for _f in 60:
			await process_frame
		var cam := Camera3D.new()
		scene.add_child(cam)
		var at: Vector3 = j[1]
		for view in 2:
			var offs := Vector3(9, 1.6, 0) if view == 0 else Vector3(6, 1.2, 7)
			if str(j[2]) == "tutorial_van":
				offs = Vector3(9, 1.6, 0) if view == 0 else Vector3(6, 1.2, 7)
			cam.global_position = at + offs
			cam.look_at(at + Vector3(0, 1.0, 0))
			cam.current = true
			for _f in 20:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out_dir.path_join("%s_%d.png" % [j[2], view]))
		scene.queue_free()
		await process_frame
	print("SHOTS DONE")
	quit()
