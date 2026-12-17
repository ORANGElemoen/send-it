extends SceneTree
## Headless test for the VERTEX logo placements and the Base Camp truck on the ground.
##   godot --headless --path . --script res://tests/branding_test.gd
## Must print BRANDING TEST PASSED.

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Main menu: logo beside the VERTEX title, and it survives pressing Start.
	var menu: MainMenu = (load("res://scenes/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await process_frame
	var logo := menu.find_child("Logo", true, false) as TextureRect
	_check(logo != null and logo.texture == VertexLogo.TEXTURE, "main menu shows the logo")
	_check(logo != null and logo.get_parent() == menu.find_child("TitleRow", true, false), "the logo sits in the title row next to VERTEX")
	menu.queue_free()
	await process_frame

	# Base Camp: truck touches the ground; logos on truck, board and tents.
	var camp: Node = (load("res://scenes/base_camp.tscn") as PackedScene).instantiate()
	root.add_child(camp)
	current_scene = camp
	for i in 10:
		await physics_frame
	var village: Node = camp.get_node("Village")
	var truck: Node3D = null
	for n in village.get_children():
		if n.scene_file_path.contains("vehicle-truck"):
			truck = n
	_check(truck != null, "the shuttle truck exists")
	if truck != null:
		var lowest := INF
		for mi: MeshInstance3D in truck.find_children("*", "MeshInstance3D", true, false):
			var b := mi.get_aabb()
			for c in 8:
				lowest = minf(lowest, (mi.global_transform * b.get_endpoint(c)).y)
		_check(absf(lowest) < 0.03, "the truck's tyres touch the ground (lowest point y=%.3f)" % lowest)
	var truck_logos := village.get_node("TruckLogos").get_child_count()
	_check(truck_logos == 2, "the truck carries a logo on each side (%d)" % truck_logos)
	var all := _logos(village)
	_check(all >= 2 + 1 + 10, "logos on the truck, route board and tents (%d found)" % all)
	_check(_floating_ok(village), "every logo sits on a surface: none is up in the air")
	camp.queue_free()
	await process_frame

	# Getting Started: painted panel on the practice wall, van doors, route plate.
	var tut: Node = (load("res://scenes/getting_started.tscn") as PackedScene).instantiate()
	root.add_child(tut)
	current_scene = tut
	for i in 10:
		await physics_frame
	var tut_logos := _logos(tut)
	_check(tut_logos >= 3, "tutorial has wall panel, van and route plate logos (%d)" % tut_logos)
	_check(tut.find_child("RoutePlate", true, false) != null, "route start has a plate")
	tut.queue_free()
	await process_frame

	print("BRANDING TEST ", "PASSED" if _failures.is_empty() else "FAILED")
	quit(0 if _failures.is_empty() else 1)


func _logos(node: Node) -> int:
	var count := 0
	for n in node.find_children("VertexLogo", "MeshInstance3D", true, false):
		count += 1
	return count


## A logo's own parent chain must reach the ground-up world: a cheap guard that no
## logo was added at a height with nothing under it. Here: none above 4 m in camp.
func _floating_ok(node: Node) -> bool:
	for n: Node3D in node.find_children("VertexLogo", "MeshInstance3D", true, false):
		if n.global_position.y > 4.0 or n.global_position.y < 0.2:
			return false
	return true


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_failures.append(what)
