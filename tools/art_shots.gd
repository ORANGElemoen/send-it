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
	# Plus a few shots beside the scattered desert plants (needs a Forest node).
	var forest := scene.find_child("Forest", true, false)
	var spots: Array[Vector3] = []
	if forest != null:
		for c in forest.get_children():
			if c is MultiMeshInstance3D and c.multimesh.mesh != null and c.multimesh.instance_count > 3 \
					and String(c.multimesh.mesh.resource_name).begins_with("cactus") and spots.size() < 3:
				spots.append(c.multimesh.get_instance_transform(1).origin)
	var n := 0
	for sp in spots:
		stages._player.teleport(sp + Vector3(0, 2, 7))
		for _f in 90:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out_dir.path_join("%s_plants_%d.png" % [tag, n]))
		n += 1
	print("SHOTS DONE")
	quit()
