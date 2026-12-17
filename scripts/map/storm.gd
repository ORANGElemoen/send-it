class_name Storm
extends Node
## A soft closing storm (Orange's call, 17 Dec). After `storm_start_sec` a wall of
## weather starts closing in on the canyon from the edges toward the open exit, like
## a battle-royale zone but gentle: it never kills you. Inside the storm grip drains
## faster (`storm_drain_extra`), stamina drains and health slowly ticks away (to a floor, so the storm alone can't kill you), rivals throw faster (`storm_throw_boost`), the fog
## thickens and the wind rises. The safe zone shrinks over `storm_close_sec` down to
## `storm_end_radius` around the exit, so the exit is where you want to be.
## Added to the canyon by main.gd (never in Base Camp or the tutorial).

## Metres past the wall over which the storm builds up to full strength.
const EDGE_BLEND := 40.0
const WALL_HEIGHT := 400.0

var tuning: Tuning = preload("res://tuning/tuning.tres")
var player: Node3D
var climber: Climber
var hud: Hud
## Middle of the safe zone: the open exit (xz is what counts).
var center := Vector3.ZERO
var elapsed := 0.0
var running := true
## 0 outside the storm, 1 deep in it (smoothed).
var _depth := 0.0
var _hurt_clock := 0.0
var _warned := false
var _started := false
var _was_inside := true
var _wall: MeshInstance3D
var _rain: CPUParticles3D
var _label: Label


static func attach(scene: Node, p: Node3D, c: Climber, h: Hud) -> Storm:
	var s := Storm.new()
	s.name = "Storm"
	s.player = p
	s.climber = c
	s.hud = h
	scene.add_child(s)
	return s


func _ready() -> void:
	add_to_group(&"storm")
	if center == Vector3.ZERO:
		for node in get_tree().get_nodes_in_group("climb_faces"):
			var face := node as ClimbFace
			if face != null and face.is_extraction:
				center = face.top_point()
	_build_visuals()


## Safe-zone radius after `t` seconds (huge before the storm starts).
func radius_at(t: float) -> float:
	if t < tuning.storm_start_sec:
		return 1.0e9
	var k := clampf((t - tuning.storm_start_sec) / tuning.storm_close_sec, 0.0, 1.0)
	return lerpf(tuning.storm_start_radius, tuning.storm_end_radius, k)


## How deep in the storm a point `dist` metres from the exit is, 0 to 1.
func depth_for(dist: float, radius: float) -> float:
	return clampf((dist - radius) / EDGE_BLEND, 0.0, 1.0)


func depth() -> float:
	return _depth


## Rivals throw this many times faster while you are in the storm.
func throw_boost() -> float:
	return lerpf(1.0, tuning.storm_throw_boost, _depth)


## 0 to 1 how far the zone has closed (0 before the storm starts).
func closed_fraction() -> float:
	return clampf((elapsed - tuning.storm_start_sec) / tuning.storm_close_sec, 0.0, 1.0)


## How hard the storm bites right now: depth, growing as the zone closes.
func severity() -> float:
	return _depth * lerpf(1.0, tuning.storm_late_factor, closed_fraction())


## Stamina (always) and health (down to the floor, once a second) drain in the storm.
func drain(delta: float) -> void:
	var sev := severity()
	if sev <= 0.0:
		_hurt_clock = 0.0
		return
	var vitals: Node = get_node_or_null(^"/root/Vitals")
	if vitals == null:
		return
	vitals.call(&"spend_stamina", tuning.storm_stamina_drain * sev * delta)
	_hurt_clock += tuning.storm_health_drain * sev * delta
	if _hurt_clock >= 1.0:
		var room: float = float(vitals.get(&"health")) - tuning.storm_health_floor
		var dmg := minf(_hurt_clock, maxf(room, 0.0))
		_hurt_clock = 0.0
		if dmg > 0.0:
			vitals.call(&"damage", dmg, "storm")


func stop() -> void:
	running = false
	_depth = 0.0
	_apply(0.0)
	_wall.visible = false
	_rain.emitting = false
	_label.visible = false


func _process(delta: float) -> void:
	if not running or not tuning.storm_enabled or player == null:
		return
	elapsed += delta
	var r := radius_at(elapsed)
	var flat := Vector2(player.global_position.x - center.x, player.global_position.z - center.z)
	var target := depth_for(flat.length(), r)
	_depth = move_toward(_depth, target, delta * 0.5)
	_apply(_depth)
	drain(delta)
	_update_wall(r)
	_update_text(r, flat.length())
	_rain.global_position = player.global_position + Vector3(0, 9, 0)
	_rain.emitting = _depth > 0.1


func _apply(d: float) -> void:
	if climber != null:
		climber.storm_scale = 1.0 + tuning.storm_drain_extra * d
	for dn in get_tree().get_nodes_in_group(&"day_night"):
		dn.set(&"storm", d)


func _update_wall(r: float) -> void:
	_wall.visible = r < 1.0e8
	if _wall.visible:
		_wall.global_position = Vector3(center.x, WALL_HEIGHT * 0.25, center.z)
		_wall.scale = Vector3(r, 1.0, r)


func _update_text(r: float, dist: float) -> void:
	var to_start := tuning.storm_start_sec - elapsed
	if not _warned and to_start <= 60.0 and to_start > 0.0:
		_warned = true
		_say("Weather turning. The storm starts closing in a minute. Think about the exit", Color("ffb347"))
	if not _started and to_start <= 0.0:
		_started = true
		_say("The storm is closing in! Get to the exit", Color("ff6b3d"))
	var inside := dist <= r
	if _started and inside != _was_inside:
		_say("You're out of the storm" if inside else "You're in the storm: grip, stamina and health drain", Color("9fe0a0") if inside else Color("ff6b3d"))
	_was_inside = inside
	if to_start > 60.0:
		_label.visible = false
	elif to_start > 0.0:
		_label.visible = true
		_label.text = "STORM IN %d:%02d" % [int(to_start) / 60, int(to_start) % 60]
		_label.modulate = Color("ffb347")
	else:
		_label.visible = true
		if inside:
			_label.text = "STORM CLOSING  edge %d m away" % int(r - dist)
			_label.modulate = Color("ffb347")
		else:
			_label.text = "IN THE STORM  exit %d m" % int(dist)
			_label.modulate = Color("ff6b3d")


func _say(text: String, col: Color) -> void:
	if hud != null:
		hud.flash(text, col)


func _build_visuals() -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.0
	mesh.bottom_radius = 1.0
	mesh.height = WALL_HEIGHT
	mesh.radial_segments = 96
	mesh.rings = 1
	mesh.cap_top = false
	mesh.cap_bottom = false
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.38, 0.32, 0.22)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_wall = MeshInstance3D.new()
	_wall.mesh = mesh
	_wall.material_override = mat
	_wall.visible = false
	_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_wall)
	_rain = CPUParticles3D.new()
	_rain.amount = 450
	_rain.lifetime = 0.7
	_rain.emitting = false
	_rain.local_coords = false
	_rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain.emission_box_extents = Vector3(14, 1, 14)
	_rain.direction = Vector3(-0.6, -1, 0.2)
	_rain.spread = 4.0
	_rain.initial_velocity_min = 24.0
	_rain.initial_velocity_max = 30.0
	_rain.gravity = Vector3.ZERO
	var streak := BoxMesh.new()
	streak.size = Vector3(0.015, 0.7, 0.015)
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(0.9, 0.85, 0.78, 0.55)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_rain.mesh = streak
	_rain.material_override = rm
	add_child(_rain)
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_label.offset_top = 62
	_label.add_theme_font_size_override("font_size", 18)
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_label.add_theme_constant_override("outline_size", 6)
	_label.visible = false
	layer.add_child(_label)
