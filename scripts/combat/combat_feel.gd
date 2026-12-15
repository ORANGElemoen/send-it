class_name CombatFeel
extends Node
## Makes hits feel like hits: a short freeze frame, camera shake, a white flash
## on whoever got hit, a flinch, a pop-up number, sparks and sound. Purely
## presentation: the rules stay in Combat.

const SPARK := Color("ffd27a")
const DUST := Color("c9a27e")

var tuning: Tuning
## Steady camera offset (aiming over the shoulder), eased in and out.
var offset := Vector2.ZERO
var _offset := Vector2.ZERO
var _shake := 0.0
var _shake_t := 0.0
var _flash_mat: StandardMaterial3D


func _init(t: Tuning) -> void:
	tuning = t
	process_mode = Node.PROCESS_MODE_ALWAYS  # keeps shaking through the freeze frame
	_flash_mat = StandardMaterial3D.new()
	_flash_mat.albedo_color = Color(1, 1, 1, 0.75)
	_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_shake = maxf(_shake - delta * 2.5 * maxf(_shake, 0.05), 0.0)
	_shake_t += delta
	_offset = _offset.lerp(offset, 1.0 - exp(-12.0 * delta))
	cam.h_offset = _offset.x + sin(_shake_t * 61.0) * _shake * 0.6
	cam.v_offset = _offset.y + cos(_shake_t * 47.0) * _shake * 0.6


## A hit landed on `model` (the target's character model) at `where`.
func hit(model: Node3D, where: Vector3, heavy: bool, text: String, col: Color) -> void:
	shake(tuning.hit_shake * (1.0 if heavy else 0.5))
	if heavy:
		freeze(tuning.hit_stop_sec)
	if model != null:
		flash(model)
		var layer := ActionLayer.for_model(model)
		if layer != null:
			layer.play(&"Hit_Chest", ActionLayer.UPPER_BODY, 1.2, 0.0, -1.0, 0.06)
	burst(where, SPARK if heavy else DUST, 18 if heavy else 10)
	if text != "":
		pop_text(where + Vector3.UP * 0.05, text, col)


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


## Freeze frame: the whole game pauses for a blink so the impact lands.
func freeze(seconds: float) -> void:
	if seconds <= 0.0 or Engine.time_scale < 1.0:
		return
	Engine.time_scale = 0.05
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = 1.0


## Flashes every mesh of a model white for a moment.
func flash(model: Node3D) -> void:
	var meshes: Array[GeometryInstance3D] = []
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var g := node as GeometryInstance3D
		if g.material_overlay == null:
			g.material_overlay = _flash_mat
			meshes.append(g)
	await get_tree().create_timer(0.09, true, false, true).timeout
	for g in meshes:
		if is_instance_valid(g) and g.material_overlay == _flash_mat:
			g.material_overlay = null


## A number or word that pops up and floats away.
func pop_text(where: Vector3, text: String, col: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 64
	label.outline_size = 14
	label.pixel_size = 0.004
	label.modulate = col
	get_tree().root.add_child(label)
	label.global_position = where
	var tw := label.create_tween()
	tw.set_parallel(true)
	tw.tween_property(label, "global_position", where + Vector3.UP * 0.7, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(label, "scale", Vector3.ONE * 1.3, 0.12).from(Vector3.ONE * 0.6)
	tw.tween_property(label, "modulate:a", 0.0, 0.35).set_delay(0.45)
	tw.chain().tween_callback(label.queue_free)


## Sparks or dust flying out from a point.
func burst(where: Vector3, col: Color, amount: int) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = amount
	p.lifetime = 0.45
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 100.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.5
	p.gravity = Vector3(0, -9, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	var s := BoxMesh.new()
	s.size = Vector3(0.03, 0.03, 0.03)
	p.mesh = s
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	p.material_override = mat
	p.finished.connect(p.queue_free)
	get_tree().root.add_child(p)
	p.global_position = where
	p.emitting = true
