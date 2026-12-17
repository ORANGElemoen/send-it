extends SceneTree
## Screenshots of the Proving Wall pitches. Run with a display:
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/pitch_shots.gd -- <out_dir>
## Untyped on purpose: --script tools can't name classes that pull in autoloads.

func _init() -> void:
	await process_frame
	var out_dir: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	var scene: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	for _f in 120:
		await process_frame
	var stage: Node3D
	for s in get_nodes_in_group("map_stages"):
		if s.stage_name == "Proving Wall":
			stage = s
	var player = scene.get_node("Player")
	var cam := Camera3D.new()
	cam.fov = 60
	root.add_child(cam)
	cam.make_current()
	# [tag, local camera pos, local look-at]
	var views := [
		["front", Vector3(0, 15, 26), Vector3(0, 14, 0)],
		["side", Vector3(34, 17, -2), Vector3(0, 15, -2)],
		["dyno", Vector3(2.5, 7.5, 6.0), Vector3(0, 7.8, 0)],
		["roof", Vector3(5.0, 15.0, 6.0), Vector3(0, 15.5, 1)],
		["slab", Vector3(6.0, 22.0, 5.0), Vector3(0, 21.5, -1.5)],
	]
	player.teleport(stage.global_transform * Vector3(-3, 0.1, 9))
	for v in views:
		cam.global_position = stage.global_transform * (v[1] as Vector3)
		cam.look_at(stage.global_transform * (v[2] as Vector3))
		for _f in 40:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out_dir.path_join("%s.png" % v[0]))
	print("SHOTS DONE")
	quit()
