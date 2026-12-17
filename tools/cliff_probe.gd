extends SceneTree
## Like place_probe.gd, but for the mountain's cliff bands: for a level and an angle round the
## mountain, finds the foot of the cliff (cliff_foot), the way into the cliff, and the shelf depth
## at which the cliff has risen to the shelf height. Untyped (--script tools can't name autoload classes).
##   godot --headless --path . --script res://tools/cliff_probe.gd

# [name, level, angle, shelf height]
const SITES := [["Shelf Hollow", 0, -1.0, 18.0], ["Terrace Hollow", 1, 0.2, 22.0], ["High Camp Hollow", 2, -1.0, 24.0],
		["Shelf Hollow b", 0, 1.4, 18.0], ["Terrace Hollow b", 1, -2.4, 22.0], ["High Camp Hollow b", 2, 2.0, 24.0]]

func _init() -> void:
	await process_frame
	var scene: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	for _f in 200:
		await process_frame
	var t = scene.get_node("Terrain")
	for s in SITES:
		var f: Vector3 = t.cliff_foot(s[1], s[2])
		var c: Vector2 = t.MOUNTAIN + t.LEVEL_OFFSET[s[1]]
		var d := (c - Vector2(f.x, f.z)).normalized()
		var side := Vector2(-d.y, d.x)
		var face := Vector2(f.x, f.z) - d * 1.0
		var foot_h: float = t.height_at(face.x, face.y)
		var q := face
		var run := 0.0
		while run < 40.0:
			var lowest := 1.0e9
			for k in [-8.0, 0.0, 8.0]:
				var pp: Vector2 = q + side * k
				lowest = minf(lowest, t.height_at(pp.x, pp.y))
			if lowest >= foot_h + s[3]:
				break
			q += d * 0.5
			run += 0.5
		var b := Basis.looking_at(Vector3(d.x, 0, d.y), Vector3.UP)
		print("%s level %d: foot_h=%.1f shelf %.1f tscn: Transform3D(%.4f, 0, %.4f, 0, 1, 0, %.4f, 0, %.4f, %.2f, %.2f, %.2f) slope_up=%.2f" % [s[0], s[1], foot_h, run, b.x.x, b.x.z, b.z.x, b.z.z, face.x, foot_h, face.y, t.slope_up(face.x, face.y)])
	quit()
