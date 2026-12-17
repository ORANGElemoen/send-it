extends SceneTree
## Wide shots of a stage from the front-above, the side and behind, to check walls are
## closed and nothing floats. With a display:
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/closure_shots.gd -- <out_dir> "<stage name>" <wall height>
## Untyped on purpose (--script tools can't name classes that pull in autoloads).

func _init() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0]
	var h := float(args[2])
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
	var views := [
		["front", Vector3(-6, h * 0.8, 26), Vector3(0, h * 0.5, 0)],
		["side", Vector3(30, h * 0.7, -2), Vector3(0, h * 0.5, -3)],
		["back", Vector3(8, h * 0.9, -34), Vector3(0, h * 0.5, -6)],
		["top", Vector3(10, h + 9, 14), Vector3(0, h, -4)],
	]
	for v in views:
		cam.global_position = stage.global_transform * (v[1] as Vector3)
		cam.look_at(stage.global_transform * (v[2] as Vector3))
		for _f in 40:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out_dir.path_join("%s_%s.png" % [args[1].replace(" ", "_").to_lower(), v[0]]))
	print("SHOTS DONE")
	quit()
