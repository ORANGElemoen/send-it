shader_type spatial;
// Both sides are drawn: seen from inside a cave or tunnel the ridge is solid, not see-through.
render_mode cull_disabled;
#include "res://assets/terrain/vertex_toon.gdshaderinc"
// Open-world terrain: red earth (flat ground) and desert rock (steep ground),
// both sampled in world space so they never stretch. Vertex colour (set in
// WorldTerrain._ground_color) still decides the broad colour bands, but only
// tints the textures instead of replacing them.

uniform sampler2D ground_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ground_nrm : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float ground_scale = 0.11;
uniform float rock_scale = 0.08;
uniform float tint_strength : hint_range(0.0, 1.0) = 0.3;
uniform float normal_strength = 0.9;
uniform float brightness = 0.62;
uniform vec3 ground_warmth = vec3(1.0, 0.8, 0.66);

varying vec3 wpos;
varying vec3 wnormal;
varying vec3 vcol;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vcol = pow(COLOR.rgb, vec3(2.2));
}

vec3 triplanar(sampler2D t, vec3 p, vec3 n, float s) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	return texture(t, p.zy * s).rgb * w.x + texture(t, p.xz * s).rgb * w.y + texture(t, p.xy * s).rgb * w.z;
}

void fragment() {
	vec3 nrm_w = FRONT_FACING ? wnormal : -wnormal;
	float flat_k = smoothstep(0.62, 0.84, nrm_w.y);
	// Two scales of the ground texture so the repeat is hard to spot.
	vec3 g = texture(ground_tex, wpos.xz * ground_scale).rgb;
	g = mix(g, texture(ground_tex, wpos.xz * ground_scale * 0.23 + 0.37).rgb, 0.45);
	vec3 r = triplanar(rock_tex, wpos, nrm_w, rock_scale);
	// Signature look: calm the busy textures toward their average colour.
	vec3 gavg = textureLod(ground_tex, wpos.xz * ground_scale, 9.0).rgb;
	vec3 ravg = textureLod(rock_tex, wpos.xz * rock_scale, 9.0).rgb;
	g = mix(g, gavg + (g - gavg) * 0.5, look_toon);
	r = mix(r, ravg + (r - ravg) * 0.5, look_toon);
	vec3 base = mix(r, g * ground_warmth, flat_k);
	// Normalise the vertex colour so it shifts hue and brightness without crushing detail.
	vec3 tint = vcol / max(dot(vcol, vec3(0.333)), 0.05) * 0.85;
	// Signature look: canyon strata on the steep rock, only while look_toon is on.
	float strata = vtx_strata(wpos) * 0.45 * look_toon * (1.0 - flat_k);
	base *= mix(vec3(1.0), vec3(0.84, 0.68, 0.66), strata);
	base *= vtx_rock_tone(wpos, 1.0 - flat_k, look_toon);
	ALBEDO = base * brightness * mix(vec3(1.0), tint, tint_strength);
	ROUGHNESS = 1.0;
	// Bumps on flat ground from the normal map, in world space.
	vec3 n = texture(ground_nrm, wpos.xz * ground_scale).rgb * 2.0 - 1.0;
	vec3 wn = normalize(nrm_w + vec3(n.x, 0.0, n.y) * normal_strength * flat_k);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	EMISSION = vtx_rim(NORMAL, VIEW, vec3(1.0, 0.6, 0.3), 0.18) * (1.0 - flat_k);
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * vtx_ramp(dot(NORMAL, LIGHT)) / PI;
}
