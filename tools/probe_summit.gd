extends SceneTree
## Prints the heights around the summit as a grid (metres). Headless is fine:
##   godot --headless --path . --script res://tools/probe_summit.gd

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 30:
		await process_frame
	var t = main.get_node("Terrain")
	var line := "     x:"
	for x in range(-60, 181, 15):
		line += "%5d" % x
	print(line)
	for z in range(-600, -379, 15):
		line = "z%5d:" % z
		for x in range(-60, 181, 15):
			line += "%5d" % int(t.height_at(x, z))
		print(line)
	quit()
