class_name Fireflies
extends Node3D
## Fireflies drifting around you at night, near the ground. Mostly glowing
## specks (particles, cheap), plus a few that really light up the ground and
## rocks around them. They follow the camera and fade in with DayNight.night.

var tuning: Tuning = preload("res://tuning/tuning.tres")
var day_night: DayNight

var _particles: GPUParticles3D
var _lights: Array[OmniLight3D] = []
var _seeds: Array[float] = []
var _ground_t := 0.0
var _near_ground := false
var _time := 0.0


func _ready() -> void:
	top_level = true
	_particles = GPUParticles3D.new()
	_particles.amount = maxi(tuning.firefly_count, 1)
	_particles.lifetime = 7.0
	_particles.preprocess = 7.0
	_particles.visibility_aabb = AABB(Vector3(-20, -6, -20), Vector3(40, 12, 40))
	_particles.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(13, 1.8, 13)
	pm.direction = Vector3(0, 0.3, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.1
	pm.initial_velocity_max = 0.5
	pm.gravity = Vector3.ZERO
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 2.5
	pm.turbulence_influence_min = 0.05
	pm.turbulence_influence_max = 0.15
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	# Each one blinks on and off over its life.
	var alpha := Gradient.new()
	alpha.offsets = PackedFloat32Array([0.0, 0.15, 0.3, 0.5, 0.7, 0.85, 1.0])
	alpha.colors = PackedColorArray([
		Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.1), Color(1, 1, 1, 1),
		Color(1, 1, 1, 0.15), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = alpha
	pm.color_ramp = ramp
	_particles.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.16, 0.16)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color("d9ff7a")
	mat.albedo_texture = _dot_texture()
	mat.disable_receive_shadows = true
	mat.no_depth_test = false
	quad.material = mat
	_particles.draw_pass_1 = quad
	_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_particles.emitting = false
	add_child(_particles)
	for i in tuning.firefly_lights:
		var light := OmniLight3D.new()
		light.light_color = Color("c9ff6a")
		light.light_energy = 0.9
		light.omni_range = 4.5
		light.shadow_enabled = false
		light.visible = false
		add_child(light)
		NightLight.tag(light, 0.0, 30.0)
		_lights.append(light)
		_seeds.append(randf() * 100.0)


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or day_night == null:
		return
	_time += delta
	_ground_t -= delta
	var cp := cam.global_position
	if _ground_t <= 0.0:
		_ground_t = 0.5
		var q := PhysicsRayQueryParameters3D.create(cp, cp + Vector3.DOWN * 9.0, 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		_near_ground = not hit.is_empty()
		if _near_ground:
			global_position = Vector3(cp.x, (hit.position as Vector3).y + 1.6, cp.z)
	# Fade the specks in as the lights go out; stop emitting by day or high on a wall.
	var on := _near_ground and day_night.night > 0.4 and tuning.firefly_count > 0
	_particles.emitting = on
	for i in _lights.size():
		var a := _seeds[i]
		# Slow wandering loops around the camera, each at its own pace.
		var r := 4.0 + 5.0 * absf(sin(a * 1.7))
		var t := _time * (0.12 + 0.05 * sin(a)) + a
		var pos := Vector3(cos(t) * r, sin(_time * 0.6 + a) * 0.5 - 0.4, sin(t * 1.3) * r)
		_lights[i].position = pos
		# Blink: lit most of the time, dimming softly.
		_lights[i].set_meta(&"night_energy", (0.5 + 0.5 * sin(_time * 1.1 + a * 3.0)) * 0.9 + 0.1 if on else 0.0)


func _dot_texture() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 32
	t.height = 32
	return t
