extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("f6d6b8")
	env.environment.ambient_light_color = Color(0.8, 0.8, 0.85)
	env.environment.ambient_light_energy = 0.6
	root.add_child(env)
	var l := DirectionalLight3D.new()
	l.rotation = Vector3(-0.8, 0.6, 0)
	root.add_child(l)
	var axe := IceAxeModel.new()
	root.add_child(axe)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.position = Vector3(0.6, 0.62, 0.25)
	cam.look_at(Vector3(0, 0.38, -0.05))
	cam.fov = 45
	cam.make_current()
	for i in 5:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("/tmp/axe.png")
	quit()
