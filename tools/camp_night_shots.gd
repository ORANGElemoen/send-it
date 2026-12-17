extends SceneTree
## Base Camp by day, dusk and night. xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/camp_night_shots.gd -- <out_dir>

func _init() -> void:
	await process_frame
	var out_dir: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	var tuning = load("res://tuning/tuning.tres")
	tuning.day_cycle_enabled = false
	var dn = load("res://scripts/daynight/day_night.gd")
	var camp := (load("res://scenes/base_camp.tscn") as PackedScene).instantiate()
	root.add_child(camp)
	for _f in 90:
		await process_frame
	var hours := {"1_noon": 12.0, "2_dusk": 18.4, "3_night": 23.0}
	for key in hours:
		dn.hour = hours[key]
		for _f in 60:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out_dir.path_join("camp_%s.png" % key))
	print("SHOTS DONE")
	quit()
