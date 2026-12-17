shader_type spatial;
// Paints the UAL mannequin as clothes by bone: each vertex takes the colour of
// the zone (skin, top, sleeve, glove, ...) of the bone that moves it most.
// Zones and colours are set by ClimberDresser from a ClimberLook.
// Lit like the rock (stepped sun light, warm rim): the art style guide's one light.
#include "res://assets/terrain/vertex_toon.gdshaderinc"

uniform int bone_zone[64];
// Linear colours (ClimberDresser converts from sRGB).
uniform vec3 zone_color[10];
uniform float roughness_value : hint_range(0.0, 1.0) = 0.85;
uniform float rim_amount : hint_range(0.0, 1.0) = 0.2;

varying vec3 v_color;

void vertex() {
	uvec4 bi = BONE_INDICES;
	vec4 bw = BONE_WEIGHTS;
	uint best = bi.x;
	float best_w = bw.x;
	if (bw.y > best_w) { best = bi.y; best_w = bw.y; }
	if (bw.z > best_w) { best = bi.z; best_w = bw.z; }
	if (bw.w > best_w) { best = bi.w; best_w = bw.w; }
	int zone = bone_zone[clamp(int(best), 0, 63)];
	v_color = zone_color[clamp(zone, 0, 9)];
}

void fragment() {
	ALBEDO = v_color;
	ROUGHNESS = roughness_value;
	SPECULAR = 0.0;
	EMISSION = vtx_rim(NORMAL, VIEW, vec3(1.0, 0.72, 0.42), 0.35 + rim_amount);
}

void light() {
	float r = vtx_ramp(dot(NORMAL, LIGHT));
	// Shade is violet, never black: lift the unlit side with the style guide's wine/plum.
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * r / PI + vec3(0.30, 0.15, 0.36) * (1.0 - r) * look_toon / PI;
}
