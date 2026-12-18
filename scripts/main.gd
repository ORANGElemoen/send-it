extends Node3D
## 3D test wall. Wires the player to the HUD and effects, handles the mouse,
## and keeps the run timer and best time.

const SavePaths := preload("res://scripts/save_paths.gd")
const RECORDS_PATH := "user://records.cfg"
static var records_path := SavePaths.resolve(RECORDS_PATH)
const BASE_CAMP_SCENE := "res://scenes/base_camp.tscn"
## V grade of the start wall, and of the map's easy, medium and hard faces,
## for Base Camp's quests.
const START_WALL_DIFFICULTY := 3
const FACE_DIFFICULTY := {1: 1, 2: 4, 3: 6}
## The Extraction Tower is the hardest route in the canyon: a double black, V7.
const EXTRACTION_DIFFICULTY := 7

## Height of the top of the start wall (metres).
@export var summit_height := 14.0

@onready var climber: Climber = $Climber
@onready var player: Player = $Player
@onready var hud: Hud = $HUD
## False until _ready has finished (it waits for the world to be built behind a loading screen).
var _wired := false
@onready var debug_panel: DebugPanel = $DebugPanel
@onready var effects: Node3D = $Effects

var run_time := 0.0
var running := false
var finished := false
var best_time := 0.0
## Names of the routes topped out this run.
var sent: Array[String] = []
var _leave_until := 0
## For the run log (scripts/systems/run_log.gd).
var _deployed_msec := 0
var _last_cause := ""
var _lost_value := 0
var _logged := false
## For the run summary (RunSummary).
var _max_height := 0.0
var _storm_sec := 0.0
var _last_haul := {}


func _ready() -> void:
	# Behind a loading screen the world is built in slices: wait for it before wiring up.
	var terrain := get_node_or_null(^"Terrain") as WorldTerrain
	if terrain != null and terrain.building:
		await terrain.built
	# The start wall and stages are built a frame at a time too.
	while _world_parts_building():
		await get_tree().process_frame
	best_time = _load_best()
	Quests.clear_run()
	hud.setup(climber, player)
	debug_panel.setup(climber)
	debug_panel.visibility_changed.connect(_on_debug_toggled)
	climber.started_climbing.connect(func() -> void: running = true)
	climber.grabbed.connect(_on_grabbed)
	climber.slipped.connect(_on_slipped)
	climber.piton_placed.connect(func(_pos: Vector3) -> void:
		var left: int = Inventory.carried_count(&"pitons")
		hud.flash("Piton in (%d left). A slip now stops here. X again pulls it out" % left, Color("c9d1d9"))
		Quests.report_event(&"piton_placed"))
	climber.piton_recovered.connect(func(_pos: Vector3) -> void:
		hud.flash("Piton back in your pack (%d)" % Inventory.carried_count(&"pitons"), Color("c9d1d9"))
		Quests.report_event(&"piton_placed", -1))
	climber.piton_failed.connect(func(reason: String) -> void: hud.flash(reason, Color("ff6b3d")))
	climber.piton_caught.connect(func(_pos: Vector3) -> void:
		hud.flash("The piton held! Hang still to get your grip back, then climb on", Color("9fe0a0"))
		Quests.report_event(&"piton_caught"))
	player.landed.connect(_on_landed)
	player.landed_on_pad.connect(func(fall_m: float) -> void:
		if fall_m > 2.0:
			hud.flash("Crash pad: soft landing", Color("9fe0a0")))
	climber.loot_picked.connect(_on_loot_picked)
	climber.loot_blocked.connect(func(_name: String) -> void: hud.flash("Pack full. Drop something to take this", Color("ff6b3d")))
	_build_summit()
	Inventory.pack_dropped.connect(_on_pack_dropped)
	Inventory.retry_kit_given.connect(_on_retry_kit)
	# Money, inventory, health and stamina (scripts/systems/).
	Expedition.attach(self, player, climber)
	# Traders and resting climbers out on the map: E to talk or sell.
	TraderDesk.attach(self, player, hud)
	# The pack you dropped last time you went down is still where you fell.
	var bag := DeathBag.spawn_saved(self)
	if bag != null:
		hud.flash("Your pack is waiting where you fell, at the light. %d m away" % int(bag.global_position.distance_to(player.global_position)), Color("ffb347"))
	# Autoload to autoload: connect once, not on every ride out.
	if not Vitals.downed.is_connected(Quests.clear_run):
		Vitals.downed.connect(Quests.clear_run)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var map := get_node_or_null(^"MapStages") as MapStages
	var side: String = ["west", "middle", "east"][map.open_exit] if map != null else "middle"
	hud.flash("Climb, loot, then top out the Extraction Tower: today it is the %s of the three on the summit (orange smoke)" % side, Color("fff3e0"))
	Storm.attach(self, player, climber, hud)
	_deployed_msec = Time.get_ticks_msec()
	_wired = true


func _process(delta: float) -> void:
	if not _wired:
		return
	if running and not finished:
		run_time += delta
	hud.update_stats(height_m(), run_time, best_time)
	_max_height = maxf(_max_height, height_m())
	var st := get_tree().get_first_node_in_group(&"storm") as Storm
	if st != null and st.running and st.depth() > 0.1:
		_storm_sec += delta
	_rescue_from_void(delta)
	if player.is_on_floor() and not player.climbing and player.global_position.y > 5.0 \
			and not Vitals.is_downed:
		_check_top(delta)
	else:
		_cancel_hold()
	_finale_gusts(delta)


## Safety net: if the player ever drops far below the world, put them back on the last
## solid ground they stood on instead of falling forever.
const VOID_Y := -60.0
var _safe_pos := Vector3.ZERO
var _safe_timer := 0.0
var _have_safe := false


func _rescue_from_void(delta: float) -> void:
	_safe_timer -= delta
	if player.is_on_floor() and player.global_position.y > -5.0 and _safe_timer <= 0.0:
		_safe_pos = player.global_position
		_safe_timer = 0.5
		_have_safe = true
	elif player.global_position.y < VOID_Y:
		player.teleport(_safe_pos + Vector3.UP * 1.0 if _have_safe else Vector3(0, 1.0, 5.0))
		hud.flash("Caught you. Back on solid ground", Color("9fe0a0"))


func _world_parts_building() -> bool:
	var canyon := get_node_or_null(^"Canyon")
	if canyon != null and bool(canyon.get("building")):
		return true
	for st in get_tree().get_nodes_in_group("map_stages"):
		if bool(st.get("building")):
			return true
	return false


var _restart_until := 0


func _unhandled_input(event: InputEvent) -> void:
	if not _wired:
		return
	if event.is_action_pressed(&"return_to_camp"):
		_ride_back()
	elif event.is_action_pressed(&"restart"):
		# Restarting mid-expedition abandons the pack, so it asks like B does.
		if Inventory.in_expedition and not finished and not Vitals.is_downed \
				and Time.get_ticks_msec() > _restart_until:
			_restart_until = Time.get_ticks_msec() + 4000
			hud.flash("Restart now and you lose your pack. Press / again to go", Color("ff6b3d"))
			return
		LoadingScreen.go_to(get_tree(), get_tree().current_scene.scene_file_path, true)
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED \
			and not debug_panel.visible and not InventoryScreen.any_open and not WorldMapScreen.any_open:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## B: back to Base Camp. Leaving before you extract costs you the pack, so it
## asks for a second press.
func _ride_back() -> void:
	if Inventory.in_expedition:
		if Time.get_ticks_msec() > _leave_until:
			_leave_until = Time.get_ticks_msec() + 4000
			hud.flash("Leave now and you lose your pack. Press B again to go", Color("ff6b3d"))
			return
		log_run("abandoned", {"value": Inventory.carried_value(), "weight": Inventory.carried_weight()})
		Quests.clear_run()
		Inventory.lose_pack()
	# Coming home with the haul gets the extraction picture.
	LoadingScreen.go_to(get_tree(), BASE_CAMP_SCENE, false, LoadingScreen.ART_EXTRACTION if finished else "")


func height_m() -> float:
	return maxf(player.global_position.y, 0.0)


func _on_debug_toggled() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if debug_panel.visible else Input.MOUSE_MODE_CAPTURED


func _on_grabbed(_limb: int, hold: Hold) -> void:
	_chalk_puff(hold.global_position + Vector3(0, 0, 0.1), 10 if hold.type == Hold.Type.CRIMP else 6)


## You went down: the pack lies where you fell (a newer bag replaces an older one).
func _on_pack_dropped(items: Array, where: Vector3) -> void:
	_lost_value = 0
	for s: Dictionary in items:
		_lost_value += ItemDB.value(s.id) * int(s.count)
	for old in get_tree().get_nodes_in_group(&"death_bags"):
		old.queue_free()
	DeathBag.spawn(self, items, where)


func _on_retry_kit(_items: Array) -> void:
	hud.flash("Starter kit: a little something to get you going again", Color("9fe0a0"))


func _on_slipped() -> void:
	hud.flash("Out of grip!", Color("ff6b3d"))


func _on_landed(fall_m: float, hard: bool) -> void:
	_chalk_puff(player.global_position, 10)
	if hard:
		hud.flash("Big fall: %.1f m" % fall_m, Color("f2c14e"))


func _on_loot_picked(item_name: String, weight_kg: float, value: int) -> void:
	Quests.report_loot(item_name, value)
	hud.flash("+ %s  %d Bolts  (+%.1f kg)" % [item_name, value, weight_kg], Color("f2c14e"))


## Standing on top of a route counts it as sent. Topping out the extraction
## route ends the run, but the world stays open: you can walk on.
func _check_top(delta: float) -> void:
	var pos := player.global_position
	var at_exit := false
	if absf(pos.x) < 5.0 and pos.z < 0.5 and pos.z > -3.5 and pos.y > summit_height - 0.1:
		_on_sent("Start Wall", START_WALL_DIFFICULTY)
	for node in get_tree().get_nodes_in_group("climb_faces"):
		var face := node as ClimbFace
		var top := face.top_point()
		if pos.y > top.y - 0.3 and Vector2(pos.x - top.x, pos.z - top.z).length() < 8.0:
			if face.is_extraction:
				# Key 6 drops you up there to look around; that doesn't count.
				if (get_node("MapStages") as MapStages).is_extraction_top(pos):
					_on_sent(face.route_name, EXTRACTION_DIFFICULTY)
					at_exit = true
					_hold_extraction(delta)
			else:
				_on_sent(face.route_name, FACE_DIFFICULTY[face.grade])


func _on_sent(route: String, difficulty: int) -> void:
	if route in sent:
		return
	sent.append(route)
	_celebrate()
	hud.flash("SENT: %s  %s" % [route, Quests.grade_name(difficulty)], Color("f2c14e"))
	Quests.report_send(route, "canyon", difficulty)


func _on_extracted() -> void:
	if finished:
		return
	finished = true
	running = false
	# The storm keeps going: the world stays open after you extract, and it runs on how long
	# you have been out in it (Orange, 17 Dec), not on whether you topped out.
	_settle_race()
	# Pack to the stash, found Bolts to the wallet, then the quests.
	var haul := Inventory.end_expedition()
	log_run("extracted", haul)
	Quests.report_extract()
	# Cheats (infinite grip) and automatic test runs don't count as records.
	var counts := not climber.tuning.infinite_grip and player.debug_move == Vector2.INF
	var new_best := counts and (best_time <= 0.0 or run_time < best_time)
	if new_best:
		best_time = run_time
		_save_best(best_time)
	_celebrate()
	var stats := run_stats("extracted", haul)
	stats["new_best"] = new_best
	hud.show_win(run_time, best_time, new_best, float(haul.get("weight", 0.0)), int(haul.get("value", 0)), stats)


## The Extraction Tower has a rival climbing it. Topping out before it does earns
## a bonus; if it got there first there is no prize (you can still extract).
func _settle_race() -> void:
	var world := get_node_or_null(^"CombatWorld") as CombatWorld
	if world == null or world.race_bot == null:
		return
	var bonus := climber.tuning.race_bonus_bolts
	if world.race_bot.finished:
		hud.flash("The rival got to the top first. No race bonus", Color("ff6b3d"))
	elif world.race_bot.started and bonus > 0:
		Inventory.add_money(bonus)
		hud.flash("You beat the rival to the top! +%d Bolts" % bonus, Color("f2c14e"))
	if world.race_bot.started and not world.race_bot.finished:
		Quests.report_event(&"race_won")


func _celebrate() -> void:
	for i in 6:
		_chalk_puff(player.global_position + Vector3(randf_range(-0.6, 0.6), randf_range(1.0, 1.8), 0.3), 14)


func _build_summit() -> void:
	# Flag pole and banner on top of the wall: the "send" point.
	var top := summit_height
	var pole := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.04
	cyl.bottom_radius = 0.04
	cyl.height = 3.0
	pole.mesh = cyl
	pole.position = Vector3(0.9, top + 1.5, -0.6)
	pole.material_override = _flat(Color("f3e9dc"))
	add_child(pole)
	var banner := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.9, 0.6, 0.03)
	banner.mesh = box
	banner.position = Vector3(1.35, top + 2.6, -0.6)
	banner.material_override = _flat(Color("e4572e"))
	add_child(banner)


static func _flat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	return m


func _chalk_puff(pos: Vector3, amount: int) -> void:
	var p := CPUParticles3D.new()
	p.position = pos
	p.one_shot = true
	p.amount = amount
	p.lifetime = 0.7
	p.explosiveness = 0.9
	p.direction = Vector3(0, 0.3, 1)
	p.spread = 70.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.6
	p.gravity = Vector3(0, -0.4, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var quad := SphereMesh.new()
	quad.radius = 0.02
	quad.height = 0.04
	p.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 1, 1, 0.8)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	p.material_override = mat
	p.finished.connect(p.queue_free)
	effects.add_child(p)
	p.emitting = true


func _load_best() -> float:
	var cfg := ConfigFile.new()
	if cfg.load(records_path) != OK:
		return 0.0
	return float(cfg.get_value("extraction", "best_time", 0.0))


func _save_best(t: float) -> void:
	var cfg := ConfigFile.new()
	cfg.load(records_path)
	cfg.set_value("extraction", "best_time", t)
	cfg.save(records_path)


## Writes this trip to the run log, once. Outcome: extracted, shuttle, died or abandoned.
## What the run summary panels show (see RunSummary.rows).
func run_stats(outcome: String, haul: Dictionary = {}) -> Dictionary:
	return {"outcome": outcome, "seconds": (Time.get_ticks_msec() - _deployed_msec) / 1000.0, "run_s": run_time,
		"best_s": best_time, "new_best": false, "height": _max_height, "sent": sent.duplicate(), "storm_sec": _storm_sec,
		"value": int(haul.get("value", 0)), "weight": float(haul.get("weight", 0.0)), "bolts": int(haul.get("bolts", 0)),
		"lost_value": _lost_value, "cause": _last_cause}


func log_run(outcome: String, haul: Dictionary) -> void:
	if _logged:
		return
	_logged = true
	var storm := get_tree().get_first_node_in_group(&"storm") as Storm
	var started := storm != null and storm.elapsed >= storm.tuning.storm_start_sec
	var seconds := (Time.get_ticks_msec() - _deployed_msec) / 1000.0
	RunLog.record(outcome, seconds, int(haul.get("value", 0)), float(haul.get("weight", 0.0)),
		_last_cause if outcome == "died" else "", started)


func _on_downed_log() -> void:
	log_run("died", {"value": _lost_value})


func _on_damaged_log(_amount: float, source: String) -> void:
	_last_cause = source


# --- The finale: gusts on the Last Pitch, then a held beacon on the pad ----------------

var _hold_t := 0.0
var _gust_t := 4.0


## You top out the open tower: the beacon lights and you must hold the pad for
## tuning.extract_hold_sec seconds (rivals and the storm can reach you). Leave and it resets.
func _hold_extraction(delta: float) -> void:
	if finished:
		return
	var hold := climber.tuning.extract_hold_sec
	if hold <= 0.0:
		_on_extracted()
		return
	if _hold_t <= 0.0:
		hud.flash("Beacon lit! Hold the pad for %d seconds" % int(hold), Color("ff6b3d"))
		Audio.play_sfx(&"extraction_beacon_activate")
	var before := ceili(hold - _hold_t)
	_hold_t += delta
	var left := hold - _hold_t
	if left <= 0.0:
		_hold_t = 0.0
		_on_extracted()
	elif ceili(left) != before:
		hud.flash("Extracting in %d" % ceili(left), Color("f2c14e"))
		Audio.play_sfx(&"extraction_countdown")


func _cancel_hold() -> void:
	if _hold_t > 0.0 and not finished:
		hud.flash("Off the pad. Extraction cancelled", Color("ff6b3d"))
	_hold_t = 0.0


## Wind gusts knock grip off while you climb the open tower's upper part. They never
## drop you below finale_gust_floor, so they pressure you without throwing you off.
func _finale_gusts(delta: float) -> void:
	if finished or not player.climbing or Vitals.is_downed:
		return
	var tn := climber.tuning
	if tn.finale_gust_grip <= 0.0:
		return
	for node in get_tree().get_nodes_in_group("climb_faces"):
		var face := node as ClimbFace
		if face == null or not face.is_extraction:
			continue
		var top := face.top_point()
		if Vector2(player.global_position.x - top.x, player.global_position.z - top.z).length() > 7.0 \
				or player.global_position.y < tn.finale_gust_from_m:
			continue
		_gust_t -= delta
		if _gust_t <= 0.0:
			_gust_t = tn.finale_gust_interval * randf_range(0.7, 1.3)
			climber.drain_grip(tn.finale_gust_grip, tn.finale_gust_floor)
			hud.flash("Gust! Hold on", Color("ffb347"))
		return
