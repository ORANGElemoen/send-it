extends Node
## Autoload "Look": the shader look of the whole game. One full-screen grade pass
## (look_post.gdshader) behind the HUD, plus glow on every scene's WorldEnvironment.
## Presets: 0 Off, 1 VERTEX (the signature look), 2 Golden Hour, 3 Storybook, 4 Logo Glow.
## F4 cycles them in game. The "toon" value drives the global shader uniform look_toon,
## which switches on the stepped light, rim and strata in vertex_rock / terrain shaders.
## Use: Look.set_preset(2). The choice is saved in user://look.cfg.

const SavePaths := preload("res://scripts/save_paths.gd")
const SHADER := preload("res://scripts/look/look_post.gdshader")

signal preset_changed(index: int)

const NAMES: Array[String] = ["Off", "VERTEX", "Golden Hour", "Storybook", "Logo Glow"]
const DEFAULT_PRESET := 1

## Shader parameters per preset (anything missing falls back to the shader default).
const PRESETS: Array[Dictionary] = [
	{},
	{ # the signature look: palette ramp, stepped light, ink edges, sun halo, paper grain
		"palette": 0.55, "saturation": 1.08, "contrast": 1.08, "tint_strength": 0.25, "vignette": 0.30,
		"bands": 8.0, "band_mix": 0.25, "outline": 0.3, "outline_width": 1.0,
		"outline_threshold": 0.17, "glow_warm": 0.6, "exposure": 0.95,
		"sun_glow": 1.0, "grain": 0.008,
	},
	{ # warm grade, violet shadows, soft vignette and bloom
		"saturation": 1.05, "contrast": 1.06, "tint_strength": 0.45, "vignette": 0.28,
		"bands": 0.0, "outline": 0.0, "glow_warm": 0.6, "exposure": 0.95,
	},
	{ # grade plus soft colour bands and thin warm ink edges: painted, illustrated
		"saturation": 1.08, "contrast": 1.08, "tint_strength": 0.45, "vignette": 0.30,
		"bands": 6.0, "band_mix": 0.55, "outline": 0.55, "outline_width": 1.0,
		"outline_threshold": 0.11, "glow_warm": 0.6, "exposure": 0.95,
	},
	{ # the logo: hot oranges, deep dark, hard facets, strong glow
		"saturation": 1.18, "contrast": 1.16, "tint_strength": 0.60, "vignette": 0.42,
		"bands": 4.0, "band_mix": 0.85, "outline": 0.0, "glow_warm": 1.0, "exposure": 0.9,
	},
]
## Environment glow per preset: intensity, bloom, HDR threshold.
const GLOW: Array[Vector3] = [
	Vector3(0.0, 0.0, 1.0), Vector3(0.35, 0.06, 0.95), Vector3(0.3, 0.05, 1.0), Vector3(0.3, 0.05, 1.0), Vector3(0.5, 0.1, 0.9),
]
## Signature shaders per preset (look_toon): 1 = stepped light, rim and strata on rock and terrain.
const TOON: Array[float] = [0.0, 1.0, 0.0, 1.0, 0.0]
## Haze per preset: sun scatter and aerial perspective (distance fades to the fog colour).
const HAZE: Array[Vector2] = [
	Vector2(0.0, 0.4), Vector2(0.4, 0.75), Vector2(0.0, 0.4), Vector2(0.3, 0.6), Vector2(0.0, 0.4),
]

var preset: int = DEFAULT_PRESET
var _layer: CanvasLayer
var _rect: ColorRect
var _mat: ShaderMaterial
var _cfg_path: String
var _day_night: Node
var _sun_check := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cfg_path = SavePaths.resolve("user://look.cfg")
	var cfg := ConfigFile.new()
	if cfg.load(_cfg_path) == OK:
		preset = clampi(int(cfg.get_value("look", "preset", DEFAULT_PRESET)), 0, NAMES.size() - 1)
	_layer = CanvasLayer.new()
	_layer.layer = -1  # above the 3D picture, under every HUD and menu
	add_child(_layer)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.material = _mat
	_layer.add_child(_rect)
	get_tree().node_added.connect(_on_node_added)
	_apply()


func _process(delta: float) -> void:
	if preset == 0 or not _rect.visible:
		return
	_sun_check -= delta
	if _sun_check <= 0.0:
		_sun_check = 1.0
		_day_night = get_tree().root.find_child("DayNight", true, false)
	_update_sun()


## Tells the post shader where the sun is on screen (and hides the halo when it is behind us).
func _update_sun() -> void:
	var glow := 0.0
	var cam := get_viewport().get_camera_3d()
	if cam != null and _day_night != null and is_instance_valid(_day_night):
		var sun := _day_night.get(&"sun") as DirectionalLight3D
		if sun != null and sun.visible:
			var dir := sun.global_basis.z  # the sun sits opposite its light direction
			var far_point := cam.global_position + dir * 1000.0
			if not cam.is_position_behind(far_point):
				var size := get_viewport().get_visible_rect().size
				var p := cam.unproject_position(far_point) / size
				_mat.set_shader_parameter(&"sun_uv", p)
				var edge := smoothstep(1.6, 0.9, maxf(absf(p.x - 0.5), absf(p.y - 0.5)) * 2.0)
				glow = edge * clampf(sun.light_energy / 0.6, 0.0, 1.0)
	_mat.set_shader_parameter(&"sun_glow", glow * float(PRESETS[preset].get("sun_glow", 0.0)))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"cycle_shader_look"):
		set_preset((preset + 1) % NAMES.size())


func set_preset(index: int, save: bool = true) -> void:
	preset = clampi(index, 0, NAMES.size() - 1)
	_apply()
	if save:
		var cfg := ConfigFile.new()
		cfg.set_value("look", "preset", preset)
		cfg.save(_cfg_path)
	preset_changed.emit(preset)


func preset_name() -> String:
	return NAMES[preset]


func _apply() -> void:
	_rect.visible = preset > 0
	RenderingServer.global_shader_parameter_set(&"look_toon", TOON[preset])
	# Reset to shader defaults, then apply the preset's values.
	for p in SHADER.get_shader_uniform_list():
		var pname: StringName = p["name"]
		_mat.set_shader_parameter(pname, null)
	for key: String in PRESETS[preset]:
		_mat.set_shader_parameter(key, PRESETS[preset][key])
	for node in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		_glow(node as WorldEnvironment)


func _on_node_added(node: Node) -> void:
	if node is WorldEnvironment:
		_glow.call_deferred(node)


func _glow(we: WorldEnvironment) -> void:
	if we == null or we.environment == null:
		return
	var g: Vector3 = GLOW[preset]
	var env := we.environment
	env.glow_enabled = g.x > 0.0
	env.glow_intensity = g.x
	env.glow_bloom = g.y
	env.glow_hdr_threshold = g.z
	env.glow_strength = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	# Haze: the far canyon fades to a warm peach, lit toward the sun (colour and density
	# belong to DayNight, which tracks the hour).
	var h: Vector2 = HAZE[preset]
	env.fog_sun_scatter = h.x
	env.fog_aerial_perspective = h.y
