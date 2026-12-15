extends Node2D
## Week 1 test wall. Wires the climber to the HUD, camera, effects and summit,
## and keeps the run timer and best time.

const RECORDS_PATH := "user://records.cfg"

@onready var climber: Climber = $Climber
@onready var camera: ShakeCamera = $Climber/Camera
@onready var hud: Hud = $HUD
@onready var debug_panel: DebugPanel = $DebugPanel
@onready var summit: Summit = $Summit
@onready var effects: Node2D = $Effects

var run_time := 0.0
var running := false
var finished := false
var best_time := 0.0
var _start_y := 0.0


func _ready() -> void:
	_start_y = climber.global_position.y
	best_time = _load_best()
	hud.setup(climber)
	debug_panel.setup(climber)
	climber.started_climbing.connect(func() -> void: running = true)
	climber.grabbed.connect(_on_grabbed)
	climber.released.connect(_on_released)
	climber.landed.connect(_on_landed)
	climber.loot_picked.connect(_on_loot_picked)
	summit.reached.connect(_on_summit)
	hud.flash("Climb to the flag", Color("f3e9dc"))


func _process(delta: float) -> void:
	if running and not finished:
		run_time += delta
	hud.update_stats(height_m(), run_time, best_time)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		get_tree().reload_current_scene()


func height_m() -> float:
	return maxf((_start_y - climber.global_position.y) / Game.PX_PER_METRE, 0.0)


func _on_grabbed(hold: Hold) -> void:
	_chalk_puff(hold.global_position, 10 if hold.type == Hold.Type.CRIMP else 6)


func _on_released(reason: String) -> void:
	if reason == "pumped":
		hud.flash("Pumped out!", Color("e4572e"))
		camera.add_trauma(0.25)


func _on_landed(fall_px: float, hard: bool) -> void:
	_chalk_puff(climber.global_position + Vector2(0, 24), 8)
	if hard:
		camera.add_trauma(climber.tuning.landing_shake)
		hud.flash("Big fall: %.0f m" % (fall_px / Game.PX_PER_METRE), Color("f2c14e"))


func _on_loot_picked(item_name: String, weight_kg: float, value: int) -> void:
	hud.flash("+ %s  $%d  (+%.1f kg)" % [item_name, value, weight_kg], Color("f2c14e"))


func _on_summit(_c: Climber) -> void:
	if finished:
		return
	finished = true
	running = false
	climber.input_enabled = false
	# Runs with the infinite grip cheat on don't count as records.
	var cheated := climber.tuning.infinite_grip
	var new_best := not cheated and (best_time <= 0.0 or run_time < best_time)
	if new_best:
		best_time = run_time
		_save_best(best_time)
	camera.add_trauma(0.3)
	for i in 5:
		_chalk_puff(climber.global_position + Vector2(randf_range(-60, 60), randf_range(-60, 20)), 12)
	hud.show_win(run_time, best_time, new_best, climber.carried_weight, climber.carried_value)


func _chalk_puff(pos: Vector2, amount: int) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.amount = amount
	p.lifetime = 0.6
	p.explosiveness = 0.9
	p.direction = Vector2.UP
	p.spread = 80.0
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 80.0
	p.gravity = Vector2(0, 60)
	p.scale_amount_min = 3.0
	p.scale_amount_max = 6.0
	p.color = Color(1, 1, 1, 0.8)
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.9))
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	p.finished.connect(p.queue_free)
	effects.add_child(p)
	p.emitting = true


func _load_best() -> float:
	var cfg := ConfigFile.new()
	if cfg.load(RECORDS_PATH) != OK:
		return 0.0
	return float(cfg.get_value("test_wall", "best_time", 0.0))


func _save_best(t: float) -> void:
	var cfg := ConfigFile.new()
	cfg.load(RECORDS_PATH)
	cfg.set_value("test_wall", "best_time", t)
	cfg.save(RECORDS_PATH)
