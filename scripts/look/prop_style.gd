class_name PropStyle
extends RefCounted
## One call to get the VERTEX item material (assets/look/vertex_prop.gdshader).
## Colours are sRGB, like StandardMaterial3D.albedo_color.

const SHADER := preload("res://assets/look/vertex_prop.gdshader")


static func material(col: Color, metal := 0.0, glow := 0.0) -> Material:
	if col.a < 1.0:
		# Glass and lenses stay see-through: a plain material, the shader is opaque only.
		var g := StandardMaterial3D.new()
		g.albedo_color = col
		g.roughness = 0.3
		g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if glow > 0.0:
			g.emission_enabled = true
			g.emission = col
			g.emission_energy_multiplier = glow
		return g
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter(&"albedo", col)
	m.set_shader_parameter(&"metal", metal)
	m.set_shader_parameter(&"glow", glow)
	return m
