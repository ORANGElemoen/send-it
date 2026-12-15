extends SceneTree
## Renders an inventory icon for every item in ItemDB from its 3D pickup model
## (LootModel.build), so the icon and the thing on the ground always match.
## Writes assets/ui/item_icons/<id>.png (transparent, 128 px). Also renders
## LootModel.UPCOMING items that aren't in ItemDB yet (named after their id).
## Needs a display (not --headless):
##   godot --path . --rendering-driver opengl3 --script res://tools/item_icons.gd [-- <sheet.png>]
## With a sheet path it also saves a labelled contact sheet there.

const SIZE := 128
const OUT := "res://assets/ui/item_icons/"


func _init() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var vp := SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1.0, 0.93, 0.85)
	env.environment.ambient_light_energy = 0.75
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 30, 0)
	sun.light_energy = 1.25
	vp.add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 200, 0)
	rim.light_energy = 0.5
	rim.light_color = Color(0.7, 0.85, 1.0)
	vp.add_child(rim)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	cam.current = true

	var shots: Array[Image] = []
	var names: Array[String] = []
	var done: Dictionary[String, bool] = {}
	var ids: Array[StringName] = []
	ids.assign(ItemDB.ITEMS.keys())
	for id in LootModel.UPCOMING:
		if not ItemDB.ITEMS.has(id):
			ids.append(id)
	for id in ids:
		# Every item gets <id>.png; the shared icon name it lists in ItemDB (like
		# ui_rock) also gets this picture, unless an earlier item already owns it.
		var files: Array[String] = [str(id)]
		var listed := str(ItemDB.info(id).get("icon", id))
		if listed != str(id) and not done.has(listed):
			files.append(listed)
		for f in files:
			done[f] = true
		var model := LootModel.build(id)
		model.rotation_degrees = LootModel.icon_turn(id)
		vp.add_child(model)
		for _f in 2:
			await process_frame
		var box := _bounds(model, Transform3D.IDENTITY)
		var c := box.get_center()
		cam.size = maxf(box.size.x, box.size.y) * 1.18
		cam.look_at_from_position(c + Vector3(0, 0, 3), c)
		for _f in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		for f in files:
			img.save_png(ProjectSettings.globalize_path(OUT + f + ".png"))
		shots.append(img)
		names.append(str(ItemDB.info(id).get("name", id)))
		model.queue_free()
		await process_frame
	if not args.is_empty():
		_sheet(shots, args[0])
	print("ITEM ICONS DONE: ", shots.size())
	quit()


## Contact sheet: icons on dark slot tiles like the inventory, names under them.
func _sheet(shots: Array[Image], path: String) -> void:
	var cols := 6
	var cell := SIZE + 24
	var rows := ceili(shots.size() / float(cols))
	var sheet := Image.create(cols * cell + 24, rows * cell + 24, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("1d1f2b"))
	for i in shots.size():
		var at := Vector2i(24 + (i % cols) * cell, 24 + (i / cols) * cell)
		sheet.fill_rect(Rect2i(at, Vector2i(SIZE, SIZE)), Color("2e3142"))
		sheet.blend_rect(shots[i], Rect2i(Vector2i.ZERO, shots[i].get_size()), at)
	sheet.save_png(path)


func _bounds(n: Node, xf: Transform3D) -> AABB:
	var box := AABB()
	var first := true
	var t := xf
	if n is Node3D:
		t = xf * (n as Node3D).transform
	if n is VisualInstance3D:
		box = t * (n as VisualInstance3D).get_aabb()
		first = false
	for ch in n.get_children():
		var cb := _bounds(ch, t)
		if cb.size == Vector3.ZERO:
			continue
		box = cb if first else box.merge(cb)
		first = false
	return box
