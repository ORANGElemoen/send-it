extends SceneTree
## Screenshot of the three loot containers: godot --path . --script res://tools/loot_shots.gd -- out.png

func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var out := "/tmp/loot.png"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	var world := Node3D.new()
	root.add_child(world)
	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	floor_mesh.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("c9a46c")
	floor_mesh.material_override = fm
	world.add_child(floor_mesh)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	world.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("9fc5d8")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("ffe9c9")
	world.add_child(env)
	var script := load("res://scripts/systems/loot_container.gd")
	for i in 3:
		var c: Node3D = script.new()
		c.set("kind", i)
		world.add_child(c)
		c.position = Vector3(-2.2 + i * 2.2, 0, 0)
		c.rotation.y = 0.5
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.8, 5.2), Vector3(0, 0.5, 0))
	await create_timer(0.5).timeout
	await process_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(out)
	quit()
