extends SceneTree
## Shots up a named route at given heights. With a display:
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/route_shots.gd -- <out_dir> "<stage name>" h1 h2 ...
## Untyped on purpose (--script tools can't name classes that pull in autoloads).

func _init() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	var scene: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	for _f in 120:
		await process_frame
	var stage: Node3D
	for s in get_nodes_in_group("map_stages"):
		if s.stage_name == args[1]:
			stage = s
	var player = scene.get_node("Player")
	var cam := Camera3D.new()
	cam.fov = 60
	root.add_child(cam)
	cam.make_current()
	player.teleport(stage.global_transform * Vector3(-3, 0.1, 9))
	for i in range(2, args.size()):
		var h := float(args[i])
		for side in [0.0, 1.0]:
			var off := Vector3(7.0 * side, h + 2.0, 9.0 - 2.0 * side)
			cam.global_position = stage.global_transform * off
			cam.look_at(stage.global_transform * Vector3(0, h, 0))
			for _f in 40:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out_dir.path_join("%s_%dm_%s.png" % [args[1].replace(" ", "_").to_lower(), int(h), "side" if side > 0 else "front"]))
	print("SHOTS DONE")
	quit()
