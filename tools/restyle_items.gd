extends SceneTree
## Every item pickup model in a grid, lit like the world, for the restyle before/after.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x900 --script res://tools/restyle_items.gd -- <out.png>

func _init() -> void:
	await process_frame
	var out: String = OS.get_cmdline_user_args()[0]
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("f6c9a4")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("c9b8e0")
	env.environment.ambient_light_energy = 0.4
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffe2b8")
	sun.rotation_degrees = Vector3(-40, 35, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 40)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("d9823f")
	ground.material_override = gm
	root.add_child(ground)
	var ids: Array = []
	for id in ItemDB.ITEMS:
		ids.append(id)
	var cols := 8
	for i in ids.size():
		var m: Node3D = LootModel.build(ids[i])
		m.position = Vector3((i % cols - (cols - 1) * 0.5) * 1.5, 0.5, (i / cols) * 1.5 - 2.0)
		m.rotation_degrees.y = -25
		root.add_child(m)
	var cam := Camera3D.new()
	cam.fov = 28
	root.add_child(cam)
	cam.position = Vector3(0, 6.0, 7.5)
	cam.look_at(Vector3(0, 0, 0.5))
	for _f in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("ITEMS SHOT ", ids.size())
	quit()
