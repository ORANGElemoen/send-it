shader_type spatial;
render_mode cull_disabled;
// VERTEX desert plants: keeps the model's own shape and leaf cut-out but recolours it
// from two palette colours (dark base, light tip), so grass reads as golden dry tufts and
// bushes as silvery sage. Same stepped sun light as the rock shader.
#include "res://assets/terrain/vertex_toon.gdshaderinc"

uniform sampler2D albedo_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 dark : source_color = vec3(0.55, 0.36, 0.14);
uniform vec3 tip : source_color = vec3(0.95, 0.76, 0.38);
uniform float height = 0.8;

varying float h;

void vertex() {
	h = clamp(VERTEX.y / height, 0.0, 1.0);
}

void fragment() {
	vec4 t = texture(albedo_tex, UV);
	if (t.a < 0.5) {
		discard;
	}
	float l = dot(t.rgb, vec3(0.3, 0.59, 0.11));
	float k = clamp(h * 0.7 + l * 0.6, 0.0, 1.0);
	ALBEDO = mix(dark, tip, k);
	ROUGHNESS = 1.0;
	EMISSION = vtx_rim(NORMAL, VIEW, vec3(1.0, 0.7, 0.35), 0.25);
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (0.35 + 0.65 * vtx_ramp(dot(NORMAL, LIGHT))) / PI;
}
