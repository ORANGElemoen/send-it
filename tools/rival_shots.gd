extends SceneTree
## Screenshots of a waiting rival and an armed roaming rival:
##   godot --path . --script res://tools/rival_shots.gd -- /out/dir

func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var dir := "/tmp"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		dir = args[0]
	var inv: Node = root.get_node("Inventory")
	inv.profile_path = "user://test_profile.cfg"
	root.get_node("MapData").set("path", "user://test_map.cfg")
	inv.reset_profile()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 90:
		await process_frame
	var world: Node = main.get_node("CombatWorld")
	var player: Node3D = main.get_node("Player")
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.current = true
	# A waiting rival at the foot of a route.
	var guard = world.bots[1]
	guard.set_physics_process(false)
	player.call("teleport", guard.foot + guard.out * 9.0 + Vector3.UP * 0.2)
	for i in 30:
		await physics_frame
	var gp: Vector3 = guard.body.global_position
	cam.look_at_from_position(gp + guard.out * 4.0 + Vector3(2.0, 1.6, 0), gp + Vector3.UP * 1.0)
	for i in 6:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(dir + "/waiting_rival.png")
	# An armed roamer in the open, with a chest beside it.
	var bot = world.roamers[0]
	bot.set_physics_process(false)
	var at := Vector3(0, 0, 40)
	var hit := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 40, at + Vector3.DOWN * 40, 1))
	at = hit["position"] if not hit.is_empty() else at
	bot.body.call("teleport", at + Vector3.UP * 0.1)
	bot.equip(&"rifle", 20)
	player.call("teleport", at + Vector3(0, 0.2, 9))
	var chest = world.call("_add_container", 1, 2, at + Vector3(2.2, 0, 1.0), RandomNumberGenerator.new(), 100.0)
	for i in 40:
		await physics_frame
	bot.body.rotation.y = 0.0
	cam.look_at_from_position(at + Vector3(-3.0, 1.7, 5.0), at + Vector3(0.6, 1.0, 0))
	for i in 6:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(dir + "/roaming_rival.png")
	quit()
