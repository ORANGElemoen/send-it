extends SceneTree
## Headless test for the loading screen. Run from the project folder:
##   godot --headless --path . --script res://tests/loading_test.gd
## Must print LOADING TEST PASSED.

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var loading: Node = root.get_node("Loading")
	loading.min_seconds = 0.6
	var arts: PackedStringArray = loading.art_paths()
	_check(not arts.is_empty(), "loading artwork found in the art folder (%d)" % arts.size())
	var stray := false
	for p in arts:
		if "logo" in p.to_lower() or p == LoadingScreen.ART_WORLD or p == LoadingScreen.ART_EXTRACTION:
			stray = true
	_check(not stray, "the logo and the one-moment pictures are not in the random pool")
	_check(ResourceLoader.exists(LoadingScreen.ART_WORLD) and ResourceLoader.exists(LoadingScreen.ART_EXTRACTION), "the van and extraction pictures exist")
	_check(loading.pick_art() != null, "a background is picked and loads")
	_check(loading.tips.size() >= 5, "there are tips to rotate")
	_check(not loading.active, "idle before use")

	var seen := PackedFloat32Array()
	var done_path := []
	loading.finished.connect(func(p: String) -> void: done_path.append(p))
	var base_camp := "res://scenes/base_camp.tscn"
	loading.go(base_camp)
	loading.go("res://scenes/main.tscn")  # a second call while loading is ignored
	_check(loading.active, "the screen is active after go()")
	await physics_frame
	var shown: Control = loading.get_node("Root")
	_check(shown.visible, "the overlay is showing")
	_check(loading.current_tip() != "", "a tip is showing")
	_check((loading.get_node("Root/Art") as TextureRect).texture != null, "background art is set")
	_check(loading.get_node("Root/Logo") != null, "the VERTEX logo is on the screen")
	var bar: ProgressBar = loading.get_node("Root/Bar")
	var first_tip: String = loading.current_tip()
	var start := Time.get_ticks_msec()
	while loading.active and Time.get_ticks_msec() - start < 20000:
		seen.append(bar.value)
		await process_frame
	_check(not loading.active, "the screen lifts when the scene is up")
	_check(Time.get_ticks_msec() - start >= 550, "it holds for the minimum time")
	_check(current_scene != null and current_scene.scene_file_path == base_camp, "Base Camp is the scene (not the ignored second call)")
	_check(done_path == [base_camp], "finished was emitted once with the path")
	var rising := true
	for i in range(1, seen.size()):
		if seen[i] + 0.01 < seen[i - 1]:
			rising = false
	_check(rising and seen.size() > 2, "the bar only ever fills (%d samples)" % seen.size())
	_check(not shown.visible, "overlay hidden afterwards")

	# Tips rotate.
	loading.tip_seconds = 0.2
	loading.min_seconds = 0.7
	loading.go("res://scenes/tent_interior.tscn")
	await create_timer(0.5).timeout
	_check(loading.current_tip() != "" , "tip text present while loading")
	var tips_seen := {}
	start = Time.get_ticks_msec()
	while loading.active and Time.get_ticks_msec() - start < 20000:
		tips_seen[loading.current_tip()] = true
		await process_frame
	_check(tips_seen.size() >= 2, "tips rotate while waiting (%d seen)" % tips_seen.size())
	print(first_tip)

	# A named picture is used as asked.
	loading.min_seconds = 0.0
	loading.go("res://scenes/base_camp.tscn", false, LoadingScreen.ART_EXTRACTION)
	await physics_frame
	var art_tex := (loading.get_node("Root/Art") as TextureRect).texture
	_check(art_tex == load(LoadingScreen.ART_EXTRACTION), "go() with art shows that picture")
	start = Time.get_ticks_msec()
	while loading.active and Time.get_ticks_msec() - start < 10000:
		await process_frame

	# Each destination has its own picture; quick reloads draw from the pool.
	for scene: String in LoadingScreen.ART_FOR_SCENE:
		var pic: String = LoadingScreen.ART_FOR_SCENE[scene]
		_check(ResourceLoader.exists(pic), "picture exists for %s" % scene)
	loading.min_seconds = 0.0
	for scene in ["res://scenes/base_camp.tscn", "res://scenes/getting_started.tscn", "res://scenes/tent_interior.tscn"]:
		loading.go(scene)
		await physics_frame
		_check((loading.get_node("Root/Art") as TextureRect).texture == load(LoadingScreen.ART_FOR_SCENE[scene]), "%s shows its own picture" % scene.get_file())
		start = Time.get_ticks_msec()
		while loading.active and Time.get_ticks_msec() - start < 15000:
			await process_frame
	var poolish := true
	for p in LoadingScreen.SPECIAL:
		if p in loading.art_paths():
			poolish = false
	_check(poolish, "named pictures are kept out of the random pool")

	# A bad path falls back without hanging.
	loading.min_seconds = 0.0
	loading.go("res://scenes/does_not_exist.tscn")
	start = Time.get_ticks_msec()
	while loading.active and Time.get_ticks_msec() - start < 10000:
		await process_frame
	_check(not loading.active, "a missing scene does not hang the loading screen")

	await _test_world_progress(loading)
	await _test_no_falling(loading)
	await _test_saved_retired_floor(loading)
	print("LOADING TEST PASSED" if _failures.is_empty() else "LOADING TEST FAILED: %s" % ", ".join(_failures))
	quit(0 if _failures.is_empty() else 1)


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_failures.append(what)


## Going to the world: the bar must move through the build (not fill at once and freeze),
## the screen waits for the world, and no single frame hangs for seconds.
func _test_world_progress(loading: Node) -> void:
	print("world build progress")
	loading.min_seconds = 0.0
	var bar: ProgressBar = loading.get_node("Root/Bar")
	loading.go("res://scenes/main.tscn")
	var values := PackedFloat32Array()
	var worst_gap := 0
	var last := Time.get_ticks_msec()
	var start := last
	while loading.active and Time.get_ticks_msec() - start < 90000:
		await process_frame
		var now := Time.get_ticks_msec()
		# The first frame instantiates the whole scene at once (not sliceable), so only the
		# build slices after it count.
		if not values.is_empty() and bar.value > 26.0:
			worst_gap = maxi(worst_gap, now - last)
		last = now
		values.append(bar.value)
	_check(not loading.active, "the screen lifts once the world is built")
	var mid := 0
	for v in values:
		if v > 30.0 and v < 99.0:
			mid += 1
	_check(mid >= 8, "the bar shows build progress between 30%% and 99%% (%d frames)" % mid)
	var main_node := current_scene
	_check(main_node != null and main_node.get("_wired") == true, "the world scene finished wiring up before the screen lifted")
	_check(worst_gap < 2500, "no build slice hangs for seconds (worst %d ms)" % worst_gap)


## Two trips into the world (the second like Orange's second van ride): the player must
## stay on solid ground the whole time, behind the loading screen and after it lifts.
func _test_no_falling(loading: Node) -> void:
	print("no falling through the floor")
	loading.min_seconds = 0.0
	for trip in 2:
		loading.go("res://scenes/main.tscn")
		var lowest := 1e9
		var start := Time.get_ticks_msec()
		while (loading.active or lowest == 1e9) and Time.get_ticks_msec() - start < 90000:
			await physics_frame
			var m := current_scene
			var p: Node3D = m.get("player") if m != null else null
			if p != null and m.scene_file_path == "res://scenes/main.tscn":
				lowest = minf(lowest, p.global_position.y)
		for i in 180:
			await physics_frame
			lowest = minf(lowest, (current_scene.get("player") as Node3D).global_position.y)
		var pl := current_scene.get("player") as Node3D
		_check(lowest > -1.0, "trip %d: the player never dropped below the floor (lowest %.2f)" % [trip + 1, lowest])
		_check(pl.is_on_floor(), "trip %d: the player is standing on the ground" % [trip + 1])
		var terrain := current_scene.get_node("Terrain") as WorldTerrain
		_check(terrain.collision_verified, "trip %d: the terrain's own ground collision was found under the start (else the old floor stays)" % [trip + 1])
		loading.go("res://scenes/base_camp.tscn")
		while loading.active:
			await physics_frame


## A main.tscn saved with its Ground already retired (y -300, hidden), as happens when the
## editor runs the terrain script and the scene is saved: the floor must come back at runtime.
func _test_saved_retired_floor(loading: Node) -> void:
	print("scene saved with the old floor retired")
	var scene := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var ground := scene.get_node("Ground") as Node3D
	ground.position.y = -300.0
	ground.visible = false
	loading.set("active", true)  # makes the terrain build in slices, like behind a loading screen
	root.add_child(scene)
	var old := current_scene
	if old != null:
		old.queue_free()  # only one world at a time, or its floor sits in the way
		await process_frame
	current_scene = scene
	var lowest := 1e9
	var restored := false
	var terrain := scene.get_node("Terrain") as WorldTerrain
	var start := Time.get_ticks_msec()
	while not terrain.collision_verified and Time.get_ticks_msec() - start < 90000:
		await physics_frame
		if terrain.building and ground.position.y == 0.0 and ground.visible:
			restored = true
		var p := scene.get("player") as Node3D
		if p != null:
			lowest = minf(lowest, p.global_position.y)
	for i in 120:
		await physics_frame
		lowest = minf(lowest, (scene.get("player") as Node3D).global_position.y)
	loading.set("active", false)
	_check(restored, "the retired Ground is put back (y 0, visible) while the world builds")
	_check(lowest > -1.0, "the player never fell (lowest %.2f)" % lowest)
	scene.queue_free()
	await process_frame
