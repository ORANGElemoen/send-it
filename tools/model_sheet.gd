extends SceneTree
## Lays models out in a grid on red earth, for approving assets.
##   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1600x900 --script res://tools/model_sheet.gd -- <out.png> <res://a.glb> <res://b.glb> ...

func _init() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("d8b898")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("c8b4a4")
	env.environment.ambient_light_energy = 0.8
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 40, 0)
	sun.light_energy = 1.1
	root.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 40)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_texture = load("res://assets/terrain/arid_red_earth/red_earth_01_1024.jpg")
	gm.albedo_color = Color(0.7, 0.55, 0.45)
	gm.uv1_scale = Vector3(18, 9, 1)
	ground.material_override = gm
	root.add_child(ground)
	var n := args.size() - 1
	var cols := 4
	for i in n:
		var scene := load(args[i + 1]) as PackedScene
		var m := scene.instantiate() as Node3D
		m.position = Vector3((i % cols - (cols - 1) * 0.5) * 3.2, 0, (i / cols) * 3.4 - 1.5)
		m.scale = Vector3.ONE * float(OS.get_environment("SHEET_SCALE") if OS.get_environment("SHEET_SCALE") != "" else "1")
		root.add_child(m)
	var cam := Camera3D.new()
	cam.fov = 45
	root.add_child(cam)
	cam.look_at_from_position(Vector3(0, 6.0, 6.5), Vector3(0, 0, 1.2))
	for _f in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0])
	quit()
