extends SceneTree
## Renders a thumbnail of every model under the given asset folders, for the
## assets contact sheet. Run with a display (not --headless):
##   godot --path . --rendering-driver opengl3 --script res://tools/asset_thumbs.gd -- <out_dir> <res://folder> ...

const SIZE := 256

func _init() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	var vp := SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.93, 0.86, 0.76)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.8, 0.85)
	env.environment.ambient_light_energy = 0.6
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_energy = 1.3
	vp.add_child(sun)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.current = true
	for i in range(1, args.size()):
		var folder: String = args[i]
		for f in DirAccess.get_files_at(folder):
			if not (f.ends_with(".gltf") or f.ends_with(".glb") or f.ends_with(".fbx")):
				continue
			var scene := load(folder.path_join(f)) as PackedScene
			if scene == null:
				print("FAILED ", f)
				continue
			var model := scene.instantiate() as Node3D
			vp.add_child(model)
			var box := _bounds(model, Transform3D.IDENTITY)
			var centre := box.get_center()
			var radius := maxf(box.size.length() * 0.5, 0.05)
			var dir := Vector3(1.0, 0.7, 1.4).normalized()
			cam.fov = 35.0
			var eye := centre + dir * radius / sin(deg_to_rad(cam.fov * 0.5)) * 1.05
			cam.look_at_from_position(eye, centre)
			for _f in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image()
			var tag := folder.get_file()
			img.save_png(out_dir.path_join(tag + "__" + f.get_basename() + ".png"))
			model.queue_free()
			await process_frame
	print("THUMBS DONE")
	quit()

func _bounds(n: Node, xf: Transform3D) -> AABB:
	var box := AABB()
	var first := true
	var t := xf
	if n is Node3D:
		t = xf * (n as Node3D).transform
	if n is VisualInstance3D:
		var b: AABB = t * (n as VisualInstance3D).get_aabb()
		box = b
		first = false
	for c in n.get_children():
		var cb := _bounds(c, t)
		if cb.size == Vector3.ZERO:
			continue
		if first:
			box = cb
			first = false
		else:
			box = box.merge(cb)
	return box
