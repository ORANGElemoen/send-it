extends SceneTree
## Screenshots of the storm. Run with a display:
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/storm_shots.gd -- <out_dir>
## Takes one shot in clear weather and one deep in the storm, near the wall.

func _init() -> void:
	await process_frame
	var out_dir: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	var scene := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	var terrain := scene.get_node("Terrain") as WorldTerrain
	var player := scene.get_node("Player") as Player
	for _f in 90:
		await process_frame
	var storm = scene.get_node("Storm")
	var at := Vector3(storm.center.x + 120.0, 0, storm.center.z + 120.0)
	player.teleport(Vector3(at.x, terrain.height_at(at.x, at.z) + 1.5, at.z))
	for _f in 60:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join("storm_1_clear.png"))
	storm.elapsed = storm.tuning.storm_start_sec + storm.tuning.storm_close_sec * 0.9
	for _f in 240:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join("storm_2_inside.png"))
	var far := Vector3(storm.center.x + 260.0, 0, storm.center.z + 40.0)
	player.teleport(Vector3(far.x, terrain.height_at(far.x, far.z) + 1.5, far.z))
	for _f in 120:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join("storm_3_edge.png"))
	print("SHOTS DONE depth=", storm.depth())
	quit()
