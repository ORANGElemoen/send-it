extends SceneTree
## Screenshots of the cliff caves and ledge camps. Run with a display:
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/cliff_shots.gd -- <out_dir> [stage name]...
## Untyped on purpose: --script tools can't name classes that pull in autoloads.

func _init() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	var scene: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	for _f in 400:
		await process_frame
	for n in root.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	var player = scene.get_node("Player")
	var cam := Camera3D.new()
	cam.fov = 60
	cam.far = 900.0
	root.add_child(cam)
	cam.make_current()
	var want: Array = args.slice(1)
	for s in get_nodes_in_group("map_stages"):
		if not (s.has_method("shelf_point") or s.has_method("summit_point")) or (not want.is_empty() and not want.has(s.stage_name)):
			continue
		var tag: String = String(s.stage_name).to_lower().replace(" ", "_")
		player.teleport(s.global_transform * Vector3(0, 0.1, 40))
		var h: float = s.height
		# [name, local camera, local look at]
		var views := [
			["front", Vector3(8, h * 0.55, 34), Vector3(0, h * 0.75, 0)],
			["shelf", Vector3(-6, h + 2.6, 5.0), Vector3(0, h + 2.0, -9)],
			["inside", Vector3(0, h + 2.4, -4.0), Vector3(0, h + 1.8, -14)],
		]
		for v in views:
			cam.global_position = s.global_transform * (v[1] as Vector3)
			cam.look_at(s.global_transform * (v[2] as Vector3))
			for _f in 90:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out_dir.path_join("%s_%s.png" % [tag, v[0]]))
	print("SHOTS DONE")
	quit()
