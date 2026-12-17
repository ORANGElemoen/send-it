extends SceneTree
## Prints the ground height around candidate crag sites so flat ones can be picked.
##   godot --headless --path . --script res://tools/crag_probe.gd
const SITES := [[-300.0, -130.0], [300.0, -150.0], [-330.0, -540.0], [320.0, -640.0], [-130.0, -660.0], [230.0, -20.0]]

func _init() -> void:
	await process_frame
	var scene: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	for _f in 200:
		await process_frame
	var t = scene.get_node("Terrain")
	for s in SITES:
		var lo := 1.0e9
		var hi := -1.0e9
		for dx in range(-12, 13, 4):
			for dz in range(-12, 13, 4):
				var h: float = t.height_at(s[0] + dx, s[1] + dz)
				lo = minf(lo, h)
				hi = maxf(hi, h)
		print("site %s: ground %.1f .. %.1f (centre %.1f) level_at=%d" % [s, lo, hi, t.height_at(s[0], s[1]), t.level_at(s[0], s[1])])
	quit()
