extends SceneTree
## Throwaway: screenshots of the axe on the back, in hand, mid-swing and the hit.
func _initialize() -> void:
	_run.call_deferred()
func _snap(path: String) -> void:
	for i in 2:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(path)
func _run() -> void:
	var inv: Node = root.get_node("Inventory")
	inv.profile_path = "user://test_profile.cfg"
	inv.reset_profile()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 30:
		await physics_frame
	var world: Node = main.get_node("CombatWorld")
	var pc: PlayerCombat = world.player_combat
	var player: Player = main.get_node("Player")
	var rig: CameraRig = main.get_node("CameraRig")
	world.combat.tuning.hit_stop_sec = 0.0
	world.combat.tuning.axe_arc_deg = 180.0
	var bot: RivalBot = world.bots[0]
	bot.set_physics_process(false)
	player.global_position = bot.body.global_position + Vector3(-1.3, 0, 0.0)
	for i in 30:
		await physics_frame
	pc.wielder.face(Vector3.BACK * -1.0)
	rig.yaw = 0.0
	rig.pitch = -0.1
	for i in 40:
		await physics_frame
	await _snap("/tmp/s_back.png")
	pc.equip(&"climbing_axe")
	pc.wielder.face(Vector3.RIGHT)
	for i in 10:
		await physics_frame
	await _snap("/tmp/s_hold.png")
	pc.swing_axe()
	for i in 22:
		await physics_frame
	await _snap("/tmp/s_windup.png")
	for i in 12:
		await physics_frame
	await _snap("/tmp/s_impact.png")
	quit()
