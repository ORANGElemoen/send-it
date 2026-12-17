extends SceneTree
## Screenshots of the Canyon Shuttle road tunnels. Run with a display:
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/shuttle_shots.gd -- <out_dir>

func _init() -> void:
	await process_frame
	var out_dir: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	var scene := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	for _f in 30:
		await process_frame
	var terrain := scene.find_child("Terrain", true, false)
	var rig := scene.find_child("CameraRig", true, false)
	var player := scene.get_node("Player")
	var n := 0
	for t: Node3D in terrain.shuttles:
		for view in 2:
			var local := [Vector3(0, 0.1, 12.0), Vector3(0, 0.1, 30.0), Vector3(0, 0.1, 44.0)][view] as Vector3
			local.y = terrain.height_at(t.to_global(local).x, t.to_global(local).z) - t.global_position.y + 0.3
			player.teleport(t.to_global(local))
			if rig != null and "yaw" in rig:
				rig.set("yaw", t.global_rotation.y + [0.0, 0.0, PI][view])
			for _f in 60:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out_dir.path_join("tunnel_%d_%d.png" % [n + 1, view]))
		n += 1
	print("SHOTS DONE")
	quit()
