extends SceneTree
## Screenshot of the run summary panel on a warm backdrop. Run with a display:
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/summary_shot.gd -- <out_dir>
## Untyped on purpose: --script tools must not name classes that pull in autoloads.

func _init() -> void:
	await process_frame
	var out_dir: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1280, 720)
	var bg := ColorRect.new()
	bg.color = Color("f27d33")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	var layer := CanvasLayer.new()
	layer.layer = 0
	layer.add_child(bg)
	root.add_child(layer)
	var hud = load("res://scripts/hud.gd").new()
	root.add_child(hud)
	var stats := {"outcome": "extracted", "seconds": 754.0, "run_s": 31.0, "best_s": 28.0, "new_best": false,
		"height": 62.4, "sent": ["Red Spire", "Extraction Tower"], "storm_sec": 95.0, "value": 430, "weight": 6.5, "bolts": 90}
	hud.show_win(31.0, 28.0, false, 6.5, 430, stats)
	for _f in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join("run_summary_extracted.png"))
	quit()
