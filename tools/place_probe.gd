extends SceneTree
## Finds where a CliffCave goes on a ridge (or cliff): walks from a valley point in a direction
## into the cliff until the ground passes the cave's top, and prints the stage transform for
## map_stages.tscn. Untyped on purpose (--script tools can't name classes that pull in autoloads).
##   godot --headless --path . --script res://tools/place_probe.gd

# [name, x, z, dir x, dir z, shelf height]
const SITES := [
	["W", -418.0, -460.0, -1.0, 0.0, 22.0],
	["E", 426.0, -385.0, 1.0, 0.0, 22.0],
	["NW", -70.0, -740.0, 0.0, -1.0, 26.0],
	["NE", 300.0, -740.0, 0.0, -1.0, 22.0],
	["SW", -300.0, 40.0, 0.0, 1.0, 22.0],
	["SE", 60.0, 40.0, 0.0, 1.0, 26.0],
]


func _init() -> void:
	await process_frame
	var scene: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	for _f in 200:
		await process_frame
	var t = scene.get_node("Terrain")
	for s in SITES:
		var p := Vector2(s[1], s[2])
		var d := Vector2(s[3], s[4]).normalized()
		var side := Vector2(-d.y, d.x)
		var h0: float = t.height_at(p.x, p.y)
		var steps := 0
		while t.height_at(p.x, p.y) < h0 + 2.0 and steps < 600:
			p += d * 0.5
			steps += 1
		var foot := p
		var foot_h: float = t.height_at(foot.x - d.x * 2, foot.y - d.y * 2)
		var hs: float = s[5]
		# The face plane is just in front of the cliff's foot. The shelf runs back to where the
		# cliff has risen to the shelf's height, all across the cave's width.
		var face := foot - d * 1.0
		var q := face
		var run := 0.0
		while run < 40.0:
			var lowest := 1.0e9
			for k in [-8.0, 0.0, 8.0]:
				var pp: Vector2 = q + side * k
				lowest = minf(lowest, t.height_at(pp.x, pp.y))
			if lowest >= foot_h + hs:
				break
			q += d * 0.5
			run += 0.5
		var b := Basis.looking_at(Vector3(d.x, 0, d.y), Vector3.UP)
		print("%s foot_h=%.1f shelf_depth=%.1f (cliff at the back reaches %.1f)" % [s[0], foot_h, run, hs])
		print("   tscn: Transform3D(%.4f, 0, %.4f, 0, 1, 0, %.4f, 0, %.4f, %.2f, %.2f, %.2f) shelf %.1f" % [b.x.x, b.x.z, b.z.x, b.z.z, face.x, foot_h, face.y, run])
	quit()
