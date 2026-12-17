extends SceneTree
## Screenshots of one scene under every shader look:
## xvfb-run -a godot --rendering-driver opengl3 --path . --script res://tools/look_shots.gd -- res://scenes/base_camp.tscn /tmp/out name [x y z yaw_deg pitch_deg]

func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	var scene_path: String = args[0]
	var out: String = args[1]
	var tag: String = args[2]
	DirAccess.make_dir_recursive_absolute(out)
	var packed := load(scene_path) as PackedScene
	var scene := packed.instantiate()
	root.add_child(scene)
	var look: Node = root.get_node(^"Look")
	await create_timer(3.0).timeout
	var cam: Camera3D = null
	if args.size() >= 8:
		cam = Camera3D.new()
		scene.add_child(cam)
		cam.global_position = Vector3(float(args[3]), float(args[4]), float(args[5]))
		cam.rotation_degrees = Vector3(float(args[7]), float(args[6]), 0)
		cam.current = true
		cam.far = 3000.0
	for i in look.NAMES.size():
		look.set_preset(i, false)
		for f in 4:
			await process_frame
		var img := root.get_viewport().get_texture().get_image()
		img.save_png("%s/%s_%d_%s.png" % [out, tag, i, String(look.NAMES[i]).replace(" ", "_").to_lower()])
	quit()
