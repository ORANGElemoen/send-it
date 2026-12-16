extends SceneTree
## Renders every LostGear kind in a row on red earth, for approving the models.
##   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1600x600 --script res://tools/lost_gear_sheet.gd -- <out.png>

func _init() -> void:
	await process_frame
	var out: String = OS.get_cmdline_user_args()[0]
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("d8b898")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("c8b4a4")
	env.environment.ambient_light_energy = 0.7
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 40, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	root.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 20)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_texture = load("res://assets/terrain/arid_red_earth/red_earth_01_1024.jpg")
	gm.albedo_color = Color(0.7, 0.55, 0.45)
	gm.uv1_scale = Vector3(14, 5, 1)
	ground.material_override = gm
	root.add_child(ground)
	var lg := LostGear.new()
	root.add_child(lg)
	lg._rng.seed = 7
	var kinds := [&"_pack", &"_bivvy", &"_stove", &"_drone", &"_rope", &"_pad"]
	for i in kinds.size():
		var r := Node3D.new()
		r.position = Vector3(-4.2 + (i % 3) * 4.2, 0, -2.2 + (i / 3) * 4.4)
		lg.add_child(r)
		lg.call(kinds[i], r)
	var cam := Camera3D.new()
	cam.fov = 45
	root.add_child(cam)
	cam.look_at_from_position(Vector3(0, 7.5, 8.5), Vector3(0, 0, 0.3))
	for _f in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	quit()
