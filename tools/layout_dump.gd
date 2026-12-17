extends SceneTree
## Dumps the world layout (heights, stages, caves, loot spots) as JSON for a top-down plan.
##   godot --headless --path . --script res://tools/layout_dump.gd -- <out.json>
## Untyped on purpose: --script tools can't name classes that pull in autoloads.

func _init() -> void:
	await process_frame
	var out: String = OS.get_cmdline_user_args()[0]
	var scene: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	for _f in 200:
		await process_frame
	var t = scene.get_node("Terrain")
	var d := {"stages": [], "mouths": [], "loot": [], "heights": []}
	var cells := 250
	for iz in cells:
		var row := []
		for ix in cells:
			var x: float = -500.0 + (ix + 0.5) * 4.0
			var z: float = -850.0 + (iz + 0.5) * 4.0
			row.append(snappedf(t.height_at(x, z), 0.5))
		d["heights"].append(row)
	for s in get_nodes_in_group("map_stages"):
		d["stages"].append([s.stage_name, s.get_class(), s.global_position.x, s.global_position.y, s.global_position.z])
	for m in t.cave_mouths:
		d["mouths"].append([m[0].x, m[0].y, m[0].z, m[1].x, m[1].z])
	for n in get_nodes_in_group("loot_spots"):
		d["loot"].append([n.global_position.x, n.global_position.y, n.global_position.z])
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	print("DUMP DONE ", d["stages"].size(), " ", d["loot"].size())
	quit()
