shader_type spatial;
render_mode cull_disabled;
// VERTEX rock: the one stone material for cliffs, boulders, tunnels and route walls.
// Triplanar rock texture with a bump map, plus the signature look (stepped sun light,
// warm rim, canyon strata) whenever Look's look_toon is on. Off = a plain textured rock.
#include "res://assets/terrain/vertex_toon.gdshaderinc"

uniform sampler2D albedo_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform float uv_scale = 0.25;
uniform float normal_scale = 1.2;
uniform bool world_space = true;
uniform bool use_vertex_color = false;
uniform float strata_strength : hint_range(0.0, 1.0) = 0.45;
uniform float rim_strength : hint_range(0.0, 2.0) = 0.6;
uniform vec3 rim_color : source_color = vec3(1.0, 0.6, 0.3);

varying vec3 tp;
varying vec3 tn;
varying vec3 wp;
varying vec3 vcol;

void vertex() {
	vcol = pow(COLOR.rgb, vec3(2.2));
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (world_space) {
		tp = wp;
		tn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	} else {
		tp = VERTEX;
		tn = NORMAL;
	}
}

void fragment() {
	vec3 w = pow(abs(tn), vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec3 px = tp * uv_scale;
	vec3 col = texture(albedo_tex, px.zy).rgb * w.x + texture(albedo_tex, px.xz).rgb * w.y + texture(albedo_tex, px.xy).rgb * w.z;
	// Signature look: calm the busy rock texture toward its average colour, so faces read as
	// clean planes and the stepped light does the shaping.
	vec3 avg = textureLod(albedo_tex, px.xz, 9.0).rgb;
	col = mix(col, avg + (col - avg) * 0.35, look_toon);
	vec3 a = col * tint.rgb;
	if (use_vertex_color) {
		a *= vcol;
	}

	float strata = vtx_strata(wp) * strata_strength * look_toon * (1.0 - abs(tn.y));
	a *= mix(vec3(1.0), vec3(0.84, 0.68, 0.66), strata);
	a *= vtx_rock_tone(wp, 1.0 - abs(tn.y), look_toon);
	ALBEDO = a;
	ROUGHNESS = 1.0;

	// Bumps: perturb the surface normal from the rock's own height map, per projection.
	vec3 n1 = texture(normal_tex, px.zy).rgb * 2.0 - 1.0;
	vec3 n2 = texture(normal_tex, px.xz).rgb * 2.0 - 1.0;
	vec3 n3 = texture(normal_tex, px.xy).rgb * 2.0 - 1.0;
	vec3 wn = tn;
	if (!world_space) {
		wn = normalize((MODEL_MATRIX * vec4(tn, 0.0)).xyz);
	}
	vec3 bump = w.x * vec3(0.0, n1.y, n1.x) + w.y * vec3(n2.x, 0.0, n2.y) + w.z * vec3(n3.x, n3.y, 0.0);
	wn = normalize((FRONT_FACING ? wn : -wn) + bump * normal_scale * 0.6 * (1.0 - 0.55 * look_toon));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);

	EMISSION = vtx_rim(NORMAL, VIEW, rim_color, rim_strength * 0.3);
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * vtx_ramp(dot(NORMAL, LIGHT)) / PI;
}
