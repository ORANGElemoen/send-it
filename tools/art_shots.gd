extends SceneTree
## Vista screenshots under every shader look, from the player's own camera at chosen places.
## xvfb-run -a godot --rendering-driver opengl3 --path . --script res://tools/art_shots.gd -- /tmp/out "Red Spire,Boulder Field" 0,1
## args: output folder, stage names (comma list), look presets to shoot (comma list of indexes, default all)

func _initialize() -> void:
	_go.call_deferred()


func _find_with(node: Node, method: String) -> Node:
	if node.has_method(method):
		return node
	for c in node.get_children():
		var r := _find_with(c, method)
		if r != null:
			return r
	return null


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var places := (args[1] as String).split(",")
	var looks: Array = []
	if args.size() > 2:
		for s in (args[2] as String).split(","):
			looks.append(int(s))
	DirAccess.make_dir_recursive_absolute(out)
	root.add_child((load("res://scenes/main.tscn") as PackedScene).instantiate())
	await create_timer(4.0).timeout
	var look: Node = root.get_node(^"Look")
	if looks.is_empty():
		for i in look.NAMES.size():
			looks.append(i)
	var stages := _find_with(root, "teleport_list")
	var player: Node3D = root.find_children("*", "CharacterBody3D", true, false).filter(func(n): return n.has_method("teleport") and not n.get("is_bot"))[0]
	for place in places:
		var st = stages.call("stage_named", place)
		if st != null:
			player.call("teleport", st.global_position + Vector3(0, 3, 12))
		await create_timer(3.0).timeout
		for i in looks:
			look.set_preset(i, false)
			for f in 4:
				await process_frame
			root.get_viewport().get_texture().get_image().save_png("%s/%s_%d_%s.png" % [out, place.replace(" ", "_").to_lower(), i, String(look.NAMES[i]).replace(" ", "_").to_lower()])
	quit()
