extends Node
## Autoload "Look": the shader look of the whole game. One full-screen grade pass
## (look_post.gdshader) behind the HUD, plus glow on every scene's WorldEnvironment.
## Presets: 0 Off, 1 Golden Hour, 2 Storybook, 3 Logo Glow. F4 cycles them in game.
## Use: Look.set_preset(2). The choice is saved in user://look.cfg.

const SavePaths := preload("res://scripts/save_paths.gd")
const SHADER := preload("res://scripts/look/look_post.gdshader")

signal preset_changed(index: int)

const NAMES: Array[String] = ["Off", "Golden Hour", "Storybook", "Logo Glow"]
const DEFAULT_PRESET := 1

## Shader parameters per preset (anything missing falls back to the shader default).
const PRESETS: Array[Dictionary] = [
	{},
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
	Vector3(0.0, 0.0, 1.0), Vector3(0.3, 0.05, 1.0), Vector3(0.3, 0.05, 1.0), Vector3(0.5, 0.1, 0.9),
]

var preset: int = DEFAULT_PRESET
var _layer: CanvasLayer
var _rect: ColorRect
var _mat: ShaderMaterial
var _cfg_path: String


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
