extends SceneTree
## Finds where each RockButte goes: on a ridge (valley point + direction into the cliff) or on a
## mountain cliff band (level + angle). The stage origin is the plateau's front edge, placed so
## the flat top is about 8 m deep before the cliff behind rises past it. Prints scene lines.
## Run on a map with no RockButte in it (the stage's own sculpting changes the ground it measures).
##   godot --headless --path . --script res://tools/butte_probe.gd
## Untyped on purpose (--script tools can't name classes that pull in autoloads).

# [node, title, kind (0 perch, 1 cave), grade, height, tier, seed, "r" x z dx dz | "m" level angle]
const SITES := [
	["HollowLedge", "Hollow Ledge", 1, 2, 20.0, 2, 31, "r", -418.0, -460.0, -1.0, 0.0],
	["EaglePerch", "Eagle Perch", 0, 1, 20.0, 1, 32, "r", 405.0, -385.0, 1.0, 0.0],
	["WindGallery", "Wind Gallery", 1, 3, 24.0, 3, 33, "r", -70.0, -740.0, 0.0, -1.0],
	["SunstoneHollow", "Sunstone Hollow", 1, 2, 22.0, 2, 34, "r", 300.0, -740.0, 0.0, -1.0],
	["LizardLedge", "Lizard Ledge", 0, 1, 20.0, 1, 35, "r", -300.0, 40.0, 0.0, 1.0],
	["KestrelNest", "Kestrel Nest", 1, 3, 24.0, 3, 36, "r", 60.0, 40.0, 0.0, 1.0],
	["RangersNook", "Ranger's Nook", 0, 1, 18.0, 1, 51, "m", 0, -1.0],
	["TerraceHollow", "Terrace Hollow", 1, 2, 22.0, 2, 52, "m", 1, 0.2],
	["HighCampCave", "High Camp Cave", 1, 3, 24.0, 3, 53, "m", 2, -1.0],
	["SkylinePerch", "Skyline Perch", 0, 2, 24.0, 3, 54, "m", 2, 2.0],
]


func _init() -> void:
	await process_frame
	var scene: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	for _f in 200:
		await process_frame
	var t = scene.get_node("Terrain")
	var out := ""
	for s in SITES:
		var p0: Vector2
		var d: Vector2
		if s[7] == "r":
			p0 = Vector2(s[8], s[9])
			d = Vector2(s[10], s[11]).normalized()
		else:
			var f: Vector3 = t.cliff_foot(s[8], s[9])
			var c: Vector2 = t.MOUNTAIN + t.LEVEL_OFFSET[s[8]]
			d = (c - Vector2(f.x, f.z)).normalized()
			p0 = Vector2(f.x, f.z) - d * 4.0
		var side := Vector2(-d.y, d.x)
		var h0: float = t.height_at(p0.x, p0.y)
		var p := p0
		var n := 0
		while t.height_at(p.x, p.y) < h0 + 2.0 and n < 800:
			p += d * 0.5
			n += 1
		# The plateau's front edge sits 2 m out from the cliff's foot; the top is as high as the cliff
		# is 9 m further in (less a metre), so the flat top is about 9 m deep and merges into the wall.
		var origin := p - d * 2.0
		var y0 := h0
		var q := origin + d * 9.0
		var lowest := 1.0e9
		for k in [-6.0, 0.0, 6.0]:
			var pp: Vector2 = q + side * k
			lowest = minf(lowest, t.height_at(pp.x, pp.y))
		var hh := clampf(lowest - y0 - 1.0, 16.0, 26.0)
		hh = snappedf(hh, 0.5)
		print("%s: h0=%.1f cliff_in_9m=%.1f -> height %.1f" % [s[0], h0, lowest, hh])
		var zx := -d.x
		var zz := -d.y
		out += '[node name="%s" type="Node3D" parent="."]\ntransform = Transform3D(%.4f, 0, %.4f, 0, 1, 0, %.4f, 0, %.4f, %.2f, %.2f, %.2f)\nscript = ExtResource("12_butte")\nstage_name = "%s"\nradius = 12.0\nseed_value = %d\nsite_name = "%s"\nkind = %d\ngrade = %d\nheight = %.1f\nhalf = Vector2(11, 9)\nedge = 5.0\nloot_tier = %d\n\n' % [
			s[0], zz, zx, -zx, zz, origin.x, y0, origin.y, s[1], s[6], s[1], s[2], s[3], hh, s[5]]
	var f2 := FileAccess.open("/tmp/butte_nodes.txt", FileAccess.WRITE)
	f2.store_string(out)
	f2.close()
	print("PROBE DONE")
	quit()
