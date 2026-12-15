extends SceneTree
## Renders every ClimberLook side by side for review (needs a display or xvfb):
##   godot --path . --rendering-driver opengl3 --script res://characters/climber_look/render_lineup.gd -- <yaw_degrees> <out.png>

var yaw := 20.0
var out := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	yaw = float(args[0]) if args.size() > 0 else 20.0
	out = args[1] if args.size() > 1 else "user://climber_lineup.png"
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1600, 900)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("f6c9a4")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c9b8e0")
	e.ambient_light_energy = 0.35
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffe1b8")
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-40, 35, 0)
	root.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(20, 20); ground.mesh = pm
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color("e39a6a"); ground.material_override = fm
	root.add_child(ground)
	var wall := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(20, 8, 0.5); wall.mesh = bm
	var wm := StandardMaterial3D.new(); wm.albedo_color = Color("d9774a"); wall.material_override = wm
	wall.position = Vector3(0, 4, -2.5)
	root.add_child(wall)
	var packed := load("res://assets/characters/universal_animation_library/AnimationLibrary_Godot_Standard.glb") as PackedScene
	for i in ClimberDresser.LOOKS.size():
		var m := packed.instantiate() as Node3D
		root.add_child(m)
		m.position = Vector3((i - 1) * 1.3, 0, 0)
		m.rotation_degrees.y = yaw
		ClimberDresser.dress(m, ClimberDresser.load_look(i))
		var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
		ap.play("Idle")
		ap.seek(0.5, true)
		ap.pause()
	var cam := Camera3D.new()
	cam.fov = 32
	root.add_child(cam)
	cam.position = Vector3(0, 1.35, 6.0)
	cam.look_at(Vector3(0, 0.95, 0))
	for k in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	quit()
